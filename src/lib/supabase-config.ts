import { createClient } from '@supabase/supabase-js'

// Supabaseの設定を改善
const supabaseUrl = process.env.NEXT_PUBLIC_SUPABASE_URL!
const supabaseAnonKey = process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY!
const supabaseServiceKey = process.env.SUPABASE_SERVICE_ROLE_KEY!

if (!supabaseUrl || !supabaseServiceKey) {
  throw new Error('Missing Supabase environment variables')
}

// 管理者用クライアント（JSONBフィールドの処理を改善）
export const supabaseAdmin = createClient(supabaseUrl, supabaseServiceKey, {
  auth: {
    autoRefreshToken: false,
    persistSession: false
  },
  db: {
    schema: 'public'
  },
  global: {
    headers: {
      'Content-Type': 'application/json',
      'Accept': 'application/json'
    }
  },
  // JSONBフィールドの処理を改善
  realtime: {
    params: {
      eventsPerSecond: 10
    }
  }
})

// 一般ユーザー用クライアント
export const supabase = createClient(supabaseUrl, supabaseAnonKey, {
  auth: {
    autoRefreshToken: true,
    persistSession: true
  },
  global: {
    headers: {
      'Content-Type': 'application/json',
      'Accept': 'application/json'
    }
  }
})

// JSONBデータの正規化関数
export function normalizeJsonbData(data: any): any {
  if (Array.isArray(data)) {
    return data.map(item => {
      if (typeof item === 'string') {
        try {
          return JSON.parse(item)
        } catch {
          return item
        }
      }
      return item
    })
  }
  return data
}

// JSONBデータの保存前処理
export function prepareJsonbData(data: any): any {
  if (Array.isArray(data)) {
    return data.map(item => {
      if (typeof item === 'object' && item !== null) {
        return item
      }
      return item
    })
  }
  return data
}
