-- 安全なJSONBデータ修正スクリプト
-- このスクリプトは段階的に実行してください

-- 1. テーブル構造を確認
SELECT 
  column_name, 
  data_type, 
  is_nullable
FROM information_schema.columns 
WHERE table_name = 'year_entries' 
  AND column_name IN ('musics', 'members');

-- 2. 現在のデータの状況を確認（型キャストを避ける）
SELECT 
  id, 
  year, 
  band,
  pg_typeof(musics) as musics_type,
  pg_typeof(members) as members_type,
  CASE 
    WHEN musics IS NULL THEN 'NULL'
    WHEN pg_typeof(musics) = 'jsonb'::regtype THEN 'JSONB'
    WHEN pg_typeof(musics) = 'text[]'::regtype THEN 'TEXT_ARRAY'
    ELSE 'OTHER: ' || pg_typeof(musics)::text
  END as musics_actual_type,
  CASE 
    WHEN members IS NULL THEN 'NULL'
    WHEN pg_typeof(members) = 'jsonb'::regtype THEN 'JSONB'
    WHEN pg_typeof(members) = 'text[]'::regtype THEN 'TEXT_ARRAY'
    ELSE 'OTHER: ' || pg_typeof(members)::text
  END as members_actual_type
FROM year_entries 
WHERE year >= 2025
ORDER BY year DESC;

-- 3. 問題のあるデータを特定（安全な方法）
SELECT 
  id, 
  year, 
  band,
  'has string array musics' as issue
FROM year_entries 
WHERE year >= 2025
  AND musics IS NOT NULL
  AND pg_typeof(musics) = 'text[]'::regtype

UNION ALL

SELECT 
  id, 
  year, 
  band,
  'has string array members' as issue
FROM year_entries 
WHERE year >= 2025
  AND members IS NOT NULL
  AND pg_typeof(members) = 'text[]'::regtype;

-- 4. テーブル構造を修正（JSONB型に変更）
-- 注意: この操作はデータを失う可能性があります。バックアップを取ってから実行してください

-- まず、musicsカラムをJSONBに変換
ALTER TABLE year_entries 
ALTER COLUMN musics TYPE jsonb 
USING CASE 
  WHEN musics IS NULL THEN '[]'::jsonb
  WHEN pg_typeof(musics) = 'text[]'::regtype THEN 
    -- text[]からjsonbに変換
    (SELECT jsonb_agg(elem::jsonb) FROM unnest(musics::text[]) AS elem)
  ELSE 
    musics::jsonb
END;

-- membersカラムも同様に変換
ALTER TABLE year_entries 
ALTER COLUMN members TYPE jsonb 
USING CASE 
  WHEN members IS NULL THEN '[]'::jsonb
  WHEN pg_typeof(members) = 'text[]'::regtype THEN 
    -- text[]からjsonbに変換
    (SELECT jsonb_agg(elem::jsonb) FROM unnest(members::text[]) AS elem)
  ELSE 
    members::jsonb
END;

-- 5. 修正後の確認
SELECT 
  id, 
  year, 
  band,
  pg_typeof(musics) as musics_type,
  pg_typeof(members) as members_type,
  musics,
  members
FROM year_entries 
WHERE year >= 2025
ORDER BY year DESC;

-- 6. JSONB配列内の文字列要素をオブジェクトに変換
UPDATE year_entries 
SET musics = (
  SELECT jsonb_agg(
    CASE 
      WHEN jsonb_typeof(elem) = 'string' THEN
        elem::jsonb
      ELSE
        elem
    END
  )
  FROM jsonb_array_elements(musics) AS elem
)
WHERE musics IS NOT NULL 
  AND jsonb_typeof(musics) = 'array'
  AND EXISTS (
    SELECT 1 
    FROM jsonb_array_elements(musics) AS elem 
    WHERE jsonb_typeof(elem) = 'string'
  );

UPDATE year_entries 
SET members = (
  SELECT jsonb_agg(
    CASE 
      WHEN jsonb_typeof(elem) = 'string' THEN
        elem::jsonb
      ELSE
        elem
    END
  )
  FROM jsonb_array_elements(members) AS elem
)
WHERE members IS NOT NULL 
  AND jsonb_typeof(members) = 'array'
  AND EXISTS (
    SELECT 1 
    FROM jsonb_array_elements(members) AS elem 
    WHERE jsonb_typeof(elem) = 'string'
  );

-- 7. 最終確認
SELECT 
  id, 
  year, 
  band,
  pg_typeof(musics) as musics_type,
  pg_typeof(members) as members_type,
  musics,
  members
FROM year_entries 
WHERE year >= 2025
ORDER BY year DESC;
