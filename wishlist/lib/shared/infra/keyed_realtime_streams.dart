import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:rxdart/rxdart.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wishlist/shared/utils/skip_replayed_error.dart';

/// Relance un chargement pour la clé. Sans argument, il rejoue le chargement
/// passé à [KeyedRealtimeStreams.watch] ; avec [override], il charge cette
/// valeur à la place (ex: un payload realtime appliqué directement) en gardant
/// le même séquencement.
typedef Reload<T> = Future<void> Function([Future<T> Function()? override]);

/// Flux de données rechargées à la demande, un par clé, rafraîchis par un
/// channel Realtime. Les repositories de flux y délèguent la mécanique
/// commune ; ils gardent leurs requêtes et leurs filtres de channel.
///
/// Chaque flux est un [BehaviorSubject] (et non un
/// `StreamController.broadcast`, qui ne rejoue rien) : un abonné qui arrive
/// après le premier chargement reçoit tout de suite la dernière valeur, puis
/// les suivantes. Le channel et le subject sont libérés quand le dernier
/// abonné part.
///
/// Le channel est abonné ici (le `channelBuilder` le retourne non abonné) pour
/// que tous les flux partagent la même gestion de son statut :
///
/// - `subscribed` : on recharge. Realtime ne rejoue pas les changements
///   validés pendant qu'on n'était pas abonné : ni ceux survenus entre le
///   premier chargement et le premier `subscribed`, ni ceux manqués pendant
///   une coupure (la reprise de l'app en arrière-plan rejoint le channel et
///   renvoie `subscribed`). Les générations de [_load] absorbent le
///   chargement en plus. Les autres statuts ne disent rien du contenu.
/// - `timedOut` : realtime_client relance lui-même le join (son timer de
///   rejoin), on se contente de loguer ; le `subscribed` qui suit recharge.
/// - `channelError` et `closed` : realtime_client rejoint seul un channel dont
///   le socket a lâché ou que le serveur a fait tomber en erreur (`phx_error`),
///   mais pas un channel dont le join a reçu une réponse d'erreur, ni celui
///   qui reçoit un événement système en erreur après `subscribed`
///   (réplication postgres_changes refusée, ex: RLS avec un JWT expiré, il
///   peut alors rester « joint » sans rien livrer), ni un channel fermé par le
///   serveur (`closed` sans demande de notre part ; nos propres leaves sont
///   ignorés). On ne sait pas toujours les distinguer : on laisse d'abord sa
///   chance à la bibliothèque, puis on abandonne le channel et on en abonne un
///   neuf, après un délai croissant ([retryDelays], qui commence après ses
///   premières tentatives de rejoin). Un `subscribed` du même channel annule la
///   reprise en attente. Tant que le socket Realtime est coupé (ex: l'OS l'a
///   fermé en arrière-plan), ou qu'une erreur est arrivée socket coupé, on ne
///   remplace rien : la bibliothèque reconnecte le socket et rejoint tous ses
///   channels, le `subscribed` qui suit recharge et annule la reprise. En
///   attendant, on réarme un délai fixe (le premier de [retryDelays]) : un
///   réarmement ne réabonne rien, il ne compte donc pas comme une tentative
///   et ne fait pas grandir le délai. Si le socket est revenu mais que la clé
///   n'a toujours pas de `subscribed`, on réarme une dernière fois pour
///   laisser le rejoin de la bibliothèque aboutir, puis on remplace le channel.
///   Une erreur reçue socket connecté, ou un `closed`, annule le réarmement en
///   attente et planifie une vraie tentative, avec le délai croissant. Le
///   compteur de tentatives ne repart de zéro qu'après [healthyAfter] sans
///   erreur suivant un `subscribed` : une erreur système arrive toujours après
///   le `subscribed` du join, le remettre à zéro dès lui ferait réabonner en
///   boucle à la cadence du premier délai.
///
/// Compromis assumé : le flux est chargé une première fois par [watch], puis
/// une seconde fois au premier `subscribed` (pour ne rien perdre entre les
/// deux), au prix d'une requête de plus à l'ouverture.
///
/// Aucun rafraîchissement explicite de la session : supabase_flutter pousse
/// les jetons rafraîchis vers realtime, et le channel neuf, abonné après le
/// délai, utilise le jeton courant.
///
/// Une instance appartient à un repository, qui doit appeler [dispose].
class KeyedRealtimeStreams {
  /// [logTag] préfixe les logs d'un rechargement en échec.
  ///
  /// [shouldEmitErrorAfterValue] décide si une erreur survenue après une
  /// première valeur doit quand même être émise (par défaut, elle est
  /// seulement loguée et la dernière valeur est conservée).
  ///
  /// [retryDelays] sont les délais avant de réabonner un channel en erreur,
  /// par tentative consécutive ; le dernier est répété. Le compteur repart de
  /// zéro quand un channel reste [healthyAfter] sans erreur après `subscribed`.
  ///
  /// [isSocketConnected] dit si le socket Realtime est connecté.
  KeyedRealtimeStreams({
    required this.logTag,
    required this.isSocketConnected,
    this.shouldEmitErrorAfterValue,
    this.retryDelays = defaultRetryDelays,
    this.healthyAfter = const Duration(seconds: 30),
  }) : assert(retryDelays.isNotEmpty, 'retryDelays must not be empty');

  static const defaultRetryDelays = [
    Duration(seconds: 5),
    Duration(seconds: 10),
    Duration(seconds: 30),
    Duration(seconds: 60),
  ];

  final String logTag;
  final bool Function(Object error)? shouldEmitErrorAfterValue;
  final List<Duration> retryDelays;
  final Duration healthyAfter;

  /// Dit si le socket Realtime est connecté (`client.realtime.isConnected`) ;
  /// `RealtimeChannel.socket` est interne à realtime_client.
  final bool Function() isSocketConnected;

  final Map<String, RealtimeChannel> _channels = {};

  /// Réabonnements en attente par clé (un seul à la fois, voir
  /// [_scheduleResubscribe]).
  final Map<String, Timer> _retryTimers = {};

  /// Clés dont le timer de [_retryTimers] est un simple réarmement (socket
  /// coupé ou clé laissée à la bibliothèque), pas une vraie tentative.
  final Set<String> _rearmKeys = {};

  /// Timers de remise à zéro de [_retryAttempts], armés par `subscribed`.
  final Map<String, Timer> _healthyTimers = {};

  /// Clés dont la dernière erreur est arrivée socket coupé : la bibliothèque
  /// rejoint seule le channel, on ne le remplace pas avant son `subscribed`.
  final Set<String> _leftToLibrary = {};

  /// Nombre de réabonnements déjà planifiés par clé depuis le dernier
  /// `subscribed`, qui choisit le délai suivant.
  final Map<String, int> _retryAttempts = {};

  /// Le type de valeur dépend de la clé : [watch] recaste le subject avec le
  /// type de la clé, une même clé ne doit donc pas servir à deux types.
  final Map<String, BehaviorSubject<dynamic>> _controllers = {};

  /// Numéro du dernier chargement lancé par clé, voir [_load].
  final Map<String, int> _loadGenerations = {};

  /// Numéro du dernier chargement émis par clé, voir [_load].
  final Map<String, int> _emittedGenerations = {};

  /// Le chargement passé à [watch], par clé, pour [reload].
  final Map<String, Future<bool> Function()> _loaders = {};

  /// Retourne le flux de [key], le crée au premier appel.
  ///
  /// À la création, [load] est lancé puis [channelBuilder] construit le channel
  /// qui rafraîchit le flux : il reçoit la fonction de rechargement à appeler à
  /// chaque changement, et retourne le channel avec ses `onPostgresChanges`
  /// mais **sans** l'abonner, c'est [KeyedRealtimeStreams] qui s'en charge.
  /// [channelBuilder] peut être rappelé pour réabonner un channel neuf après
  /// une erreur : il doit créer un nouveau channel à chaque appel.
  ///
  /// Si [skipEqual], une valeur égale (`==`) à la valeur courante n'est pas
  /// ré-émise par le flux. Sans lui, chaque rechargement est émis, mais un
  /// StreamProvider ou FutureProvider Riverpod construit dessus filtre aussi
  /// ses mises à jour par `==` (Riverpod 3 ; Riverpod 2 notifiait à chaque
  /// évènement) : ses écouteurs ne voient un changement que si la valeur est
  /// différente. Le paramètre ne compte donc que pour les abonnés directs du
  /// flux.
  Stream<T> watch<T>(
    String key, {
    required Future<T> Function() load,
    required RealtimeChannel Function(Reload<T> reload) channelBuilder,
    bool skipEqual = false,
  }) {
    // ignore: close_sinks - fermé dans _cleanup
    final existing = _controllers[key] as BehaviorSubject<T>?;
    if (existing != null) {
      // Une erreur sans valeur : on relance un chargement pour qu'un retry
      // (ex: ref.invalidate) puisse réussir.
      if (existing.hasError && !existing.hasValue) {
        _load(key, existing, load, skipEqual);
        // L'erreur en cache est celle qu'on retente : on n'en rejoue pas
        // l'erreur périmée, on attend le résultat du rechargement (valeur, ou
        // nouvelle erreur s'il échoue encore).
        return existing.skipReplayedError();
      }
      return existing.stream;
    }

    late final BehaviorSubject<T> controller;
    controller = BehaviorSubject<T>(
      onCancel: () => _cleanup(key, controller),
    );
    _controllers[key] = controller;

    Future<void> reload([Future<T> Function()? override]) =>
        _load(key, controller, override ?? load, skipEqual);
    _loaders[key] = () => _load(key, controller, load, skipEqual);
    reload();

    _subscribe(key, controller, channelBuilder(reload), channelBuilder, reload);

    return controller.stream;
  }

  /// Recharge tout de suite le flux de [key], comme un événement Realtime, et
  /// retourne sa valeur une fois chargée : celle de ce chargement, ou d'un
  /// plus récent déjà émis. Pour une écriture qu'aucun événement ne signale.
  ///
  /// `null` si personne n'écoute [key], ou si le chargement a échoué (le flux
  /// garde alors sa dernière valeur, peut-être d'avant l'écriture).
  Future<T?> reload<T>(String key) async {
    // ignore: close_sinks - fermé dans _cleanup
    final controller = _controllers[key] as BehaviorSubject<T>?;
    final load = _loaders[key];
    if (controller == null || load == null) {
      return null;
    }
    final loaded = await load();
    if (!loaded || controller.isClosed || !controller.hasValue) {
      return null;
    }
    return controller.value;
  }

  /// Abonne [channel], enregistré pour [key], et réagit à son statut (voir la
  /// doc de la classe). Les statuts d'un channel remplacé, ou d'une clé
  /// nettoyée, sont ignorés.
  void _subscribe<T>(
    String key,
    BehaviorSubject<T> controller,
    RealtimeChannel channel,
    RealtimeChannel Function(Reload<T> reload) channelBuilder,
    Reload<T> reload,
  ) {
    _channels[key] = channel;
    channel.subscribe((status, error) {
      if (!identical(_controllers[key], controller) ||
          !identical(_channels[key], channel)) {
        return;
      }
      switch (status) {
        case RealtimeSubscribeStatus.subscribed:
          _cancelRetry(key);
          _leftToLibrary.remove(key);
          // Pas de remise à zéro immédiate, voir la doc de la classe.
          _healthyTimers.remove(key)?.cancel();
          _healthyTimers[key] = Timer(healthyAfter, () {
            _healthyTimers.remove(key);
            _retryAttempts.remove(key);
          });
          reload();
        case RealtimeSubscribeStatus.timedOut:
          debugPrint('[Wishy $logTag] channel $key timed out, retrying');
        case RealtimeSubscribeStatus.channelError:
          debugPrint('[Wishy $logTag] channel $key error: $error');
          final connected = isSocketConnected();
          if (connected) {
            _leftToLibrary.remove(key);
          } else {
            _leftToLibrary.add(key);
          }
          _healthyTimers.remove(key)?.cancel();
          _scheduleResubscribe(
            key,
            controller,
            channel,
            channelBuilder,
            reload,
            rearm: !connected,
          );
        case RealtimeSubscribeStatus.closed:
          // Nos propres leaves sont écartés plus haut : le channel n'est plus
          // le courant de la clé.
          debugPrint('[Wishy $logTag] channel $key closed by the server');
          _leftToLibrary.remove(key);
          _healthyTimers.remove(key)?.cancel();
          _scheduleResubscribe(
            key,
            controller,
            channel,
            channelBuilder,
            reload,
          );
      }
    });
  }

  /// Annule le timer en attente de [key], réarmement ou tentative.
  void _cancelRetry(String key) {
    _retryTimers.remove(key)?.cancel();
    _rearmKeys.remove(key);
  }

  /// Planifie le remplacement de [channel] par un channel neuf.
  ///
  /// Une vraie tentative attend un délai croissant et compte dans
  /// [_retryAttempts]. Avec [rearm], on attend seulement que la bibliothèque
  /// rejoigne seule le channel : délai fixe (le premier de [retryDelays]),
  /// sans compter de tentative. Sans effet si une tentative est déjà planifiée
  /// pour la clé (erreurs en rafale d'un même channel), ou si un réarmement
  /// l'est déjà ; une vraie tentative remplace un réarmement en attente.
  void _scheduleResubscribe<T>(
    String key,
    BehaviorSubject<T> controller,
    RealtimeChannel channel,
    RealtimeChannel Function(Reload<T> reload) channelBuilder,
    Reload<T> reload, {
    bool rearm = false,
  }) {
    if (_retryTimers.containsKey(key)) {
      if (rearm || !_rearmKeys.contains(key)) {
        return;
      }
      _cancelRetry(key);
    }
    final Duration delay;
    if (rearm) {
      _rearmKeys.add(key);
      delay = retryDelays.first;
    } else {
      final attempt = _retryAttempts[key] ?? 0;
      _retryAttempts[key] = attempt + 1;
      delay = retryDelays[min(attempt, retryDelays.length - 1)];
    }

    _retryTimers[key] = Timer(delay, () {
      _cancelRetry(key);
      // Un cleanup ou un dispose a pu passer entre-temps.
      if (!identical(_controllers[key], controller) ||
          !identical(_channels[key], channel)) {
        return;
      }
      // Socket coupé : la bibliothèque le reconnecte et rejoint seule ses
      // channels, remplacer le nôtre ne ferait que rouvrir le socket pour rien.
      // Socket revenu mais clé encore laissée à la bibliothèque : un dernier
      // délai pour son rejoin, puis on remplace.
      final connected = isSocketConnected();
      if (!connected || _leftToLibrary.remove(key)) {
        debugPrint('[Wishy $logTag] leaving $key to the client');
        _scheduleResubscribe(
          key,
          controller,
          channel,
          channelBuilder,
          reload,
          rearm: true,
        );
        return;
      }
      debugPrint('[Wishy $logTag] resubscribing channel $key');
      try {
        final fresh = channelBuilder(reload);
        // Le channel courant change avant le leave de l'ancien : le `closed`
        // qu'il peut émettre tout de suite est ignoré. Le leave part sans
        // attendre sa réponse : le client retire le channel de sa liste à la
        // fermeture, et un channel neuf n'a pas à l'attendre.
        _channels[key] = fresh;
        unawaited(_leave(channel));
        _subscribe(key, controller, fresh, channelBuilder, reload);
      } catch (e, st) {
        debugPrint('[Wishy $logTag] resubscribe of $key failed: $e');
        debugPrint(st.toString());
        // Le channel courant est le neuf si c'est son abonnement qui a échoué.
        _scheduleResubscribe(
          key,
          controller,
          _channels[key] ?? channel,
          channelBuilder,
          reload,
        );
      }
    });
  }

  Future<void> _leave(RealtimeChannel channel) async {
    try {
      await channel.unsubscribe();
    } catch (e) {
      debugPrint('[Wishy $logTag] leaving a channel failed: $e');
    }
  }

  /// Charge une valeur avec [load] et l'émet sur [controller].
  ///
  /// Les rechargements ne sont pas séquencés. Un résultat n'est émis que s'il
  /// est plus récent que le dernier émis pour la clé : un résultat plus ancien
  /// qui termine après un plus récent est ignoré (sinon, rejoué par le
  /// [BehaviorSubject], il resterait en cache), mais un plus ancien qui termine
  /// avant est gardé, il évite d'attendre le suivant.
  ///
  /// Une erreur n'est émise que tant qu'aucune valeur n'a été émise et qu'aucun
  /// rechargement plus récent n'est en cours : sinon elle remplacerait la
  /// dernière bonne valeur pour les abonnés suivants, ou un résultat à venir.
  /// [shouldEmitErrorAfterValue] peut la faire émettre quand même.
  ///
  /// Retourne `true` si le chargement a réussi : sa valeur, ou une plus
  /// récente, est celle du flux.
  Future<bool> _load<T>(
    String key,
    BehaviorSubject<T> controller,
    Future<T> Function() load,
    bool skipEqual,
  ) async {
    // Un controller fermé (ex: callback tardif d'un ancien channel) ne doit pas
    // avancer la génération partagée, il rendrait périmé le chargement du
    // nouveau controller de la même clé.
    if (controller.isClosed) {
      return false;
    }
    final generation = _loadGenerations[key] = (_loadGenerations[key] ?? 0) + 1;

    try {
      final value = await load();
      if (controller.isClosed) {
        return false;
      }
      // Un plus récent a déjà été émis : il vaut celui-ci
      if (generation <= (_emittedGenerations[key] ?? 0)) {
        return true;
      }
      _emittedGenerations[key] = generation;
      if (!skipEqual || !controller.hasValue || controller.value != value) {
        controller.add(value);
      }
      return true;
    } catch (e, st) {
      if (controller.isClosed || _loadGenerations[key] != generation) {
        return false;
      }
      final emitAfterValue = shouldEmitErrorAfterValue?.call(e) ?? false;
      if (controller.hasValue && !emitAfterValue) {
        debugPrint('[Wishy $logTag] reload failed, keeping last value: $e');
        debugPrint(st.toString());
      } else {
        // Une erreur acceptée par [shouldEmitErrorAfterValue] (ex: un wish
        // supprimé) n'est pas passagère : elle avance la génération émise, un
        // résultat plus ancien qui termine après elle ne doit pas la remplacer
        // (le subject le garderait et le rejouerait). Une erreur passagère
        // n'avance rien : un résultat plus ancien mais bon reste utile.
        if (emitAfterValue) {
          _emittedGenerations[key] = generation;
        }
        controller.addError(e, st);
      }
      return false;
    }
  }

  void _cleanup(String key, BehaviorSubject<dynamic> controller) {
    // Ignore un cancel tardif d'un ancien controller (ex: pendant dispose) si
    // la clé a été reprise par un nouveau.
    if (!identical(_controllers[key], controller)) {
      return;
    }
    // Sans risque : [_load] ignore les controllers fermés, aucun ancien
    // chargement ne peut écrire dans la génération d'un futur controller.
    _loadGenerations.remove(key);
    _emittedGenerations.remove(key);
    _loaders.remove(key);
    _cancelRetry(key);
    _healthyTimers.remove(key)?.cancel();
    _retryAttempts.remove(key);
    _leftToLibrary.remove(key);
    // Retiré avant le leave : le `closed` qu'il peut émettre tout de suite est
    // ignoré (le channel n'est plus le courant de la clé).
    final channel = _channels.remove(key);
    if (channel != null) {
      unawaited(_leave(channel));
    }
    controller.close();
    _controllers.remove(key);
  }

  /// Ferme tous les channels puis tous les flux.
  ///
  /// Les channels sont quittés avec [RealtimeChannel.unsubscribe] et non
  /// `SupabaseClient.removeChannel` : dans realtime_client 2.11.0,
  /// `removeChannel` fait `unsubscribe` puis déconnecte le socket Realtime
  /// partagé si plus aucun channel n'y est enregistré, ce qui n'a pas de sens
  /// pour libérer une clé. `unsubscribe` envoie le leave et le client retire
  /// lui-même le channel de sa liste à la fermeture.
  Future<void> dispose() async {
    // Un cancel pendant les await déclenche onCancel -> _cleanup, qui modifie
    // _channels et _controllers : on itère donc sur des copies.
    final channels = _channels.values.toList();
    _channels.clear();
    for (final timer in _retryTimers.values) {
      timer.cancel();
    }
    _retryTimers.clear();
    _rearmKeys.clear();
    for (final timer in _healthyTimers.values) {
      timer.cancel();
    }
    _healthyTimers.clear();
    _retryAttempts.clear();
    _leftToLibrary.clear();
    try {
      // Tous les leave partent ensemble, et un channel qui échoue n'empêche ni
      // les autres ni la fermeture des flux (l'erreur est relancée à la fin).
      await Future.wait(channels.map((channel) async => channel.unsubscribe()));
    } finally {
      final controllers = Map.of(_controllers);
      _controllers.clear();
      for (final controller in controllers.values) {
        await controller.close();
      }
      // Les générations des clés fermées : pas celles d'une clé reprise par un
      // nouveau controller pendant la fermeture.
      for (final key in controllers.keys) {
        if (!_controllers.containsKey(key)) {
          _loadGenerations.remove(key);
          _emittedGenerations.remove(key);
          _loaders.remove(key);
        }
      }
    }
  }
}
