-- シンプルなJSONBデータ修正スクリプト
-- このスクリプトは段階的に実行してください

-- 1. 現在のデータの状況を確認
SELECT 
  id, 
  year, 
  band, 
  jsonb_typeof(musics) as musics_type,
  jsonb_typeof(members) as members_type,
  musics,
  members 
FROM year_entries 
WHERE year >= 2025
ORDER BY year DESC;

-- 2. 問題のあるデータを特定
SELECT 
  id, 
  year, 
  band,
  'musics has string elements' as issue
FROM year_entries 
WHERE musics IS NOT NULL 
  AND jsonb_typeof(musics) = 'array'
  AND EXISTS (
    SELECT 1 
    FROM jsonb_array_elements(musics) AS elem 
    WHERE jsonb_typeof(elem) = 'string'
  )

UNION ALL

SELECT 
  id, 
  year, 
  band,
  'members has string elements' as issue
FROM year_entries 
WHERE members IS NOT NULL 
  AND jsonb_typeof(members) = 'array'
  AND EXISTS (
    SELECT 1 
    FROM jsonb_array_elements(members) AS elem 
    WHERE jsonb_typeof(elem) = 'string'
  );

-- 3. musicsフィールドの修正（1件ずつ安全に実行）
-- まず特定のIDでテストしてください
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
WHERE id = 'cf4fea07-446e-4f18-9369-bf459c08bd4c'  -- 2025年のID
  AND musics IS NOT NULL 
  AND jsonb_typeof(musics) = 'array'
  AND EXISTS (
    SELECT 1 
    FROM jsonb_array_elements(musics) AS elem 
    WHERE jsonb_typeof(elem) = 'string'
  );

-- 4. 修正結果を確認
SELECT 
  id, 
  year, 
  band, 
  musics
FROM year_entries 
WHERE id = 'cf4fea07-446e-4f18-9369-bf459c08bd4c';

-- 5. テストが成功したら、他のレコードも修正
-- 注意: このクエリは一度に実行してください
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

-- 6. membersフィールドも同様に修正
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
  jsonb_typeof(musics) as musics_type,
  jsonb_typeof(members) as members_type
FROM year_entries 
WHERE year >= 2025
ORDER BY year DESC;
