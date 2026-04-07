import fetch from 'node-fetch';
import { createClient } from '@supabase/supabase-js';
import dotenv from 'dotenv';
import path from 'path';
import { fileURLToPath } from 'url';

// .env.local 파일 로드
const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
dotenv.config({ path: path.join(__dirname, '.env.local') });

// ============================================
// Pokemon TCG API 데이터 적재 스크립트
// ============================================

const POKEMON_TCG_API = 'https://api.pokemontcg.io/v2';
const SUPABASE_URL = process.env.SUPABASE_URL;
const SUPABASE_KEY = process.env.SUPABASE_SERVICE_ROLE_KEY;

if (!SUPABASE_URL || !SUPABASE_KEY) {
  console.error('❌ 환경변수 설정 필요: SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY');
  process.exit(1);
}

const supabase = createClient(SUPABASE_URL, SUPABASE_KEY);

// Pokemon TCG API에서 데이터 가져오기 (페이지네이션 처리)
async function fetchFromAPI(endpoint, options = {}) {
  const allData = [];
  let pageSize = options.pageSize || 250;
  let page = 1;

  while (true) {
    let url = `${POKEMON_TCG_API}/${endpoint}?pageSize=${pageSize}&page=${page}`;
    
    if (options.query) {
      url += `&q=${options.query}`;
    }
    
    try {
      console.log(`📥 요청: ${url}`);
      const response = await fetch(url, {
        headers: options.apiKey ? { 'X-Api-Key': options.apiKey } : {}
      });

      if (!response.ok) {
        throw new Error(`API Error: ${response.status}`);
      }

      const data = await response.json();
      
      console.log(`📊 API 응답 구조:`, Object.keys(data));
      console.log(`📊 count:`, data.count);
      console.log(`📊 totalCount:`, data.totalCount);
      
      if (!data.data || data.data.length === 0) {
        break;
      }
      
      allData.push(...data.data);
      
      // 10개 페이지마다만 로그 출력
      if (page % 10 === 0 || page === 1) {
        console.log(`✅ ${endpoint} 페이지 ${page} 로드: ${data.data.length}개 (총: ${data.totalCount})`);
      }

      // 모든 데이터를 로드했으면 종료
      if (allData.length >= (data.totalCount || 999999)) {
        console.log(`✅ 모든 페이지 로드 완료 (총 ${allData.length}개)`);
        break;
      }
      
      page++;
      await new Promise(resolve => setTimeout(resolve, 1000)); // 1초 대기
    } catch (error) {
      console.error(`❌ API 요청 실패 (${endpoint}, 페이지 ${page}):`, error.message);
      break;
    }
  }

  return allData;
}

// 카드 세트 동기화
async function syncSets() {
  console.log('\n🔄 Pokemon 세트 데이터 동기화 중...');
  
  try {
    const sets = await fetchFromAPI('sets');
    console.log(`✅ ${sets.length}개 세트 데이터 수집 완료`);

    if (sets.length === 0) {
      console.warn('⚠️ 세트 데이터가 없습니다.');
      return false;
    }

    const BATCH_SIZE = 100;
    let savedCount = 0;

    for (let i = 0; i < sets.length; i += BATCH_SIZE) {
      const batch = sets.slice(i, i + BATCH_SIZE);
      
      const formattedSets = batch.map(set => ({
        id: set.id,
        name: set.name,
        series: set.series,
        total_cards: set.total,
        logo_url: set.images?.logo,
        symbol_url: set.images?.symbol,
        release_date: set.releaseDate
      }));

      const { error } = await supabase
        .from('pokemon_sets')
        .upsert(formattedSets, { onConflict: 'id' });

      if (error) {
        console.error(`❌ 세트 배치 ${i / BATCH_SIZE + 1} 저장 실패:`, error.message);
      } else {
        savedCount += formattedSets.length;
        console.log(`📝 ${savedCount}/${sets.length} 세트 저장됨...`);
      }
    }

    console.log('✅ 세트 데이터 저장 완료');
    return true;
  } catch (error) {
    console.error('❌ 세트 동기화 실패:', error.message);
    return false;
  }
}

// 카드 데이터 동기화
async function syncCards(setId = null) {
  console.log('\n🔄 Pokemon 카드 데이터 동기화 중...');
  
  try {
    const query = setId ? `set.id:${setId}` : '';
    const cards = await fetchFromAPI('cards', { query });
    
    console.log(`✅ ${cards.length}개 카드 데이터 수집 완료`);

    if (cards.length === 0) {
      console.warn('⚠️ 카드 데이터가 없습니다.');
      return false;
    }

    const BATCH_SIZE = 50;
    let savedCount = 0;

    for (let i = 0; i < cards.length; i += BATCH_SIZE) {
      const batch = cards.slice(i, i + BATCH_SIZE);
      
      const formattedCards = batch.map(card => ({
        id: card.id,
        name: card.name,
        type: card.types || [],
        hp: card.hp,
        rarity: card.rarity,
        card_number: card.number,
        set_id: card.set?.id,
        set_name: card.set?.name,
        image_url: card.images?.small || card.images?.large,
        description: card.evolvesFrom ? `진화 from: ${card.evolvesFrom}` : null,
        attacks: card.attacks ? JSON.stringify(card.attacks) : null,
        abilities: card.abilities ? JSON.stringify(card.abilities) : null
      }));

      const { error } = await supabase
        .from('pokemon_cards')
        .upsert(formattedCards, { onConflict: 'id' });

      if (error) {
        console.error(`❌ 카드 배치 ${i / BATCH_SIZE + 1} 저장 실패:`, error.message);
      } else {
        savedCount += formattedCards.length;
        // 10배치마다만 로그 출력
        if ((i / BATCH_SIZE + 1) % 10 === 0 || i === 0) {
          console.log(`📝 ${savedCount}/${cards.length} 카드 저장됨...`);
        }
      }
    }

    console.log('✅ 카드 데이터 저장 완료');
    return true;
  } catch (error) {
    console.error('❌ 카드 동기화 실패:', error.message);
    return false;
  }
}

// 메인 실행
async function main() {
  console.log('🚀 Pokemon TCG 데이터 동기화 시작...\n');
  
  try {
    const setsOk = await syncSets();
    const cardsOk = await syncCards();
    
    if (setsOk && cardsOk) {
      console.log('\n✅ 모든 데이터 동기화 완료!');
    } else {
      console.log('\n⚠️ 일부 데이터 동기화 실패');
    }
  } catch (error) {
    console.error('❌ 동기화 실패:', error.message);
    process.exit(1);
  }
}

main();
