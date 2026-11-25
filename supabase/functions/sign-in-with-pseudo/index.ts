import { createClient } from 'npm:@supabase/supabase-js@2.45.0';
import {
  clientIp,
  errorToResponse,
  invalidCredentialsResponse,
  parseSignInBody,
  validationFailedResponse,
  type ErrorResponse
} from './pseudo_sign_in.ts';
const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type'
};
const jsonHeaders = {
  ...corsHeaders,
  'Content-Type': 'application/json'
};
console.info('Sign in with pseudo function started');

function json(body: unknown, status: number) {
  return new Response(JSON.stringify(body), {
    headers: jsonHeaders,
    status
  });
}
function errorResponse({ status, body }: ErrorResponse) {
  return json(body, status);
}
const authOptions = {
  autoRefreshToken: false,
  persistSession: false
};
// Signs in with a pseudo and a password. The email is resolved here and never
// leaves the server: the response only carries the session tokens.
Deno.serve(async (req)=>{
  // Handle CORS preflight requests
  if (req.method === 'OPTIONS') {
    return new Response('ok', {
      headers: corsHeaders
    });
  }
  if (req.method !== 'POST') {
    return json({
      code: 'method_not_allowed',
      message: 'Method not allowed'
    }, 405);
  }
  try {
    const parsed = parseSignInBody(await req.json().catch(()=>null));
    if (!parsed.ok) {
      return errorResponse(validationFailedResponse(parsed.message));
    }
    const { pseudo, password } = parsed.value;
    // With a secret key, the end-user IP is forwarded so Auth rate-limits per
    // user instead of per Edge Function IP
    // (https://supabase.com/docs/guides/auth/rate-limits, "IP address
    // forwarding": legacy anon/service_role keys are not supported). Without
    // it, every pseudo sign-in would share one rate limit: refuse instead of
    // degrading silently, before touching the database.
    const secretKey = Deno.env.get('SB_SECRET_KEY');
    if (!secretKey) {
      console.error('SB_SECRET_KEY is missing: pseudo sign-in is disabled');
      return errorResponse(errorToResponse(null));
    }
    // Same reason: without the end-user IP, Auth would rate-limit on the
    // function IP, shared by every pseudo sign-in.
    const ip = clientIp(req.headers);
    if (!ip) {
      console.error('No cf-connecting-ip header: pseudo sign-in is refused');
      return errorResponse(errorToResponse(null));
    }
    const supabaseUrl = Deno.env.get('SUPABASE_URL') ?? '';
    const supabaseAdmin = createClient(supabaseUrl, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '', {
      auth: authOptions
    });
    // Exact match, same semantics as the former get_email_by_pseudo SQL function.
    const { data: profile, error: profileError } = await supabaseAdmin.from('profiles').select('id').eq('pseudo', pseudo).maybeSingle();
    if (profileError) {
      console.error('Error resolving pseudo:', profileError.code);
      return errorResponse(errorToResponse(null));
    }
    if (!profile) {
      return errorResponse(invalidCredentialsResponse());
    }
    const { data: userData, error: userError } = await supabaseAdmin.auth.admin.getUserById(profile.id);
    if (userError) {
      console.error('Error loading user:', userError.status, userError.code);
      return errorResponse(errorToResponse(null));
    }
    const email = userData.user?.email;
    if (!email) {
      return errorResponse(invalidCredentialsResponse());
    }
    // Second client, only used to sign in.
    const signInClient = createClient(supabaseUrl, secretKey, {
      auth: authOptions,
      global: {
        headers: {
          'sb-forwarded-for': ip
        }
      }
    });
    const { data, error } = await signInClient.auth.signInWithPassword({
      email,
      password
    });
    if (error) {
      if (typeof error.status !== 'number') {
        // Only status and code are logged: the message could echo the email.
        console.error('Sign-in failed without status:', error.name);
      } else if (error.status === 401 || error.status === 403) {
        console.error('Auth refused the API key of the function:', error.status, error.code);
      }
      return errorResponse(errorToResponse(error));
    }
    return json({
      access_token: data.session.access_token,
      refresh_token: data.session.refresh_token
    }, 200);
  } catch (error) {
    // Name only: the error could carry the email or the password.
    console.error('Unexpected sign-in error:', (error as Error)?.name);
    return errorResponse(errorToResponse(null));
  }
});
