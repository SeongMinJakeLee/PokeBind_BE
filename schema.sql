-- Supabase Pokemon TCG Dex Database Schema

-- 1. Users 테이블 (Supabase Auth와 통합)
CREATE TABLE IF NOT EXISTS users (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  username TEXT UNIQUE NOT NULL,
  email TEXT UNIQUE NOT NULL,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc', NOW()),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc', NOW())
);

-- 2. Pokemon 카드 테이블
CREATE TABLE IF NOT EXISTS pokemon_cards (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  type TEXT[], -- ARRAY of types (예: ['Fire', 'Grass'])
  hp INTEGER,
  rarity TEXT, -- Common, Uncommon, Rare, Holo Rare 등
  card_number TEXT NOT NULL,
  set_id TEXT NOT NULL, -- 카드 세트 ID
  set_name TEXT NOT NULL, -- 카드 세트 이름 (예: 'Base Set')
  image_url TEXT,
  description TEXT,
  attacks JSONB, -- 공격 정보 저장
  abilities JSONB, -- 능력 정보 저장
  created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc', NOW()),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc', NOW())
);

CREATE INDEX idx_pokemon_cards_type ON pokemon_cards USING GIN(type);
CREATE INDEX idx_pokemon_cards_set_id ON pokemon_cards(set_id);
CREATE INDEX idx_pokemon_cards_rarity ON pokemon_cards(rarity);
CREATE INDEX idx_pokemon_cards_name ON pokemon_cards(name);

-- 3. Pokemon 카드 세트 테이블
CREATE TABLE IF NOT EXISTS pokemon_sets (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  series TEXT,
  total_cards INTEGER,
  logo_url TEXT,
  symbol_url TEXT,
  release_date DATE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc', NOW())
);

-- 4. 사용자 카드 소유 테이블
CREATE TABLE IF NOT EXISTS user_cards (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  card_id TEXT NOT NULL REFERENCES pokemon_cards(id) ON DELETE CASCADE,
  quantity INTEGER DEFAULT 1,
  condition TEXT, -- Mint, Near Mint, Lightly Played 등
  created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc', NOW()),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc', NOW()),
  UNIQUE(user_id, card_id)
);

CREATE INDEX idx_user_cards_user_id ON user_cards(user_id);
CREATE INDEX idx_user_cards_card_id ON user_cards(card_id);

-- 5. 찜 목록 (즐겨찾기) 테이블
CREATE TABLE IF NOT EXISTS user_favorites (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  card_id TEXT NOT NULL REFERENCES pokemon_cards(id) ON DELETE CASCADE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc', NOW()),
  UNIQUE(user_id, card_id)
);

CREATE INDEX idx_user_favorites_user_id ON user_favorites(user_id);
CREATE INDEX idx_user_favorites_card_id ON user_favorites(card_id);

-- 6. 데이터 동기화 로그 (API 업데이트 추적)
CREATE TABLE IF NOT EXISTS sync_logs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  sync_type TEXT NOT NULL, -- 'cards', 'sets' 등
  last_sync_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc', NOW()),
  total_records INTEGER,
  status TEXT DEFAULT 'success', -- 'success', 'failed', 'pending'
  error_message TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc', NOW())
);

-- 7. Row Level Security (RLS) 정책 활성화
ALTER TABLE users ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_cards ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_favorites ENABLE ROW LEVEL SECURITY;

-- 8. RLS 정책 설정

-- Users: 자신의 정보만 조회 및 수정 가능
CREATE POLICY "Users can view their own profile" 
  ON users FOR SELECT 
  USING (auth.uid() = id);

CREATE POLICY "Users can update their own profile" 
  ON users FOR UPDATE 
  USING (auth.uid() = id);

-- Pokemon Cards: 모두 조회 가능
CREATE POLICY "Pokemon cards are publicly readable" 
  ON pokemon_cards FOR SELECT 
  USING (true);

-- User Cards: 자신의 데이터만 조회 및 수정 가능
CREATE POLICY "Users can view their own cards" 
  ON user_cards FOR SELECT 
  USING (auth.uid() = user_id);

CREATE POLICY "Users can insert their own cards" 
  ON user_cards FOR INSERT 
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own cards" 
  ON user_cards FOR UPDATE 
  USING (auth.uid() = user_id);

CREATE POLICY "Users can delete their own cards" 
  ON user_cards FOR DELETE 
  USING (auth.uid() = user_id);

-- User Favorites: 자신의 찜 목록만 조회 및 수정 가능
CREATE POLICY "Users can view their own favorites" 
  ON user_favorites FOR SELECT 
  USING (auth.uid() = user_id);

CREATE POLICY "Users can insert their own favorites" 
  ON user_favorites FOR INSERT 
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can delete their own favorites" 
  ON user_favorites FOR DELETE 
  USING (auth.uid() = user_id);

-- Pokemon Sets: 모두 조회 가능
CREATE POLICY "Pokemon sets are publicly readable" 
  ON pokemon_sets FOR SELECT 
  USING (true);
