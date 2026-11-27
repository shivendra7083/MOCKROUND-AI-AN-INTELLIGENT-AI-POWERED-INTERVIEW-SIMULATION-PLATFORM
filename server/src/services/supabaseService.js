const config = require('../config/env');
const { createClient } = require('@supabase/supabase-js');

let supabase = null;

if (config.supabase.url && config.supabase.serviceRoleKey) {
    supabase = createClient(config.supabase.url, config.supabase.serviceRoleKey);
    console.log('[SupabaseService] Initialized Supabase client');
} else {
    console.warn('[SupabaseService] Supabase credentials missing. Database features will be disabled.');
}

module.exports = supabase;
