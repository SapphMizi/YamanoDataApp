-- 段階的なJSONB修正スクリプト
-- 各ステップを順番に実行してください

-- ステップ1: テーブル構造を確認
SELECT 
  column_name, 
  data_type, 
  is_nullable
FROM information_schema.columns 
WHERE table_name = 'year_entries' 
  AND column_name IN ('musics', 'members');

-- ステップ2: データ型を確認
SELECT 
  id, 
  year, 
  band,
  pg_typeof(musics) as musics_type,
  pg_typeof(members) as members_type
FROM year_entries 
WHERE year >= 2025
ORDER BY year DESC
LIMIT 3;

-- ステップ3: 問題のあるレコードを特定
SELECT 
  id, 
  year, 
  band,
  CASE 
    WHEN pg_typeof(musics) = 'text[]'::regtype THEN 'TEXT_ARRAY'
    WHEN pg_typeof(musics) = 'jsonb'::regtype THEN 'JSONB'
    ELSE 'OTHER'
  END as musics_type,
  CASE 
    WHEN pg_typeof(members) = 'text[]'::regtype THEN 'TEXT_ARRAY'
    WHEN pg_typeof(members) = 'jsonb'::regtype THEN 'JSONB'
    ELSE 'OTHER'
  END as members_type
FROM year_entries 
WHERE year >= 2025;

-- ステップ4: text[]型のデータを確認（存在する場合）
SELECT 
  id, 
  year, 
  band,
  musics as musics_text_array,
  members as members_text_array
FROM year_entries 
WHERE year >= 2025
  AND pg_typeof(musics) = 'text[]'::regtype
LIMIT 1;

-- ステップ5: テーブル構造を修正
-- 注意: この操作は重要な変更です。バックアップを取ってから実行してください

-- musicsカラムをJSONBに変換
ALTER TABLE year_entries 
ALTER COLUMN musics TYPE jsonb 
USING CASE 
  WHEN musics IS NULL THEN '[]'::jsonb
  WHEN pg_typeof(musics) = 'text[]'::regtype THEN 
    (SELECT jsonb_agg(elem::jsonb) FROM unnest(musics::text[]) AS elem)
  ELSE 
    musics::jsonb
END;

-- membersカラムをJSONBに変換
ALTER TABLE year_entries 
ALTER COLUMN members TYPE jsonb 
USING CASE 
  WHEN members IS NULL THEN '[]'::jsonb
  WHEN pg_typeof(members) = 'text[]'::regtype THEN 
    (SELECT jsonb_agg(elem::jsonb) FROM unnest(members::text[]) AS elem)
  ELSE 
    members::jsonb
END;

-- ステップ6: 変換後の確認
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

-- ステップ7: JSONB配列内の文字列要素をオブジェクトに変換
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

-- ステップ8: 最終確認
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
