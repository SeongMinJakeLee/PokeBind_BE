# 🚀 Supabase 설정 가이드

## 1단계: Supabase 프로젝트 생성

1. https://supabase.com 방문
2. 계정 생성 또는 로그인
3. 새 프로젝트 생성:
   - **Project Name**: `pokemon-tcg-dex`
   - **Database Password**: 안전한 비밀번호 (기억하기!)
   - **Region**: 가장 가까운 지역 선택
4. 프로젝트 생성 대기 (약 2-3분)

---

## 2단계: API 키 확보

1. Supabase 대시보드에서 `Settings` → `API` 클릭
2. 다음 정보 복사:
   - **Project URL**: `https://xxxxx.supabase.co`
   - **anon public key**: `eyJhbGc...`
   - **service_role key**: `eyJhbGc...` (⚠️ 보안: 서버에서만 사용)

---

## 3단계: 데이터베이스 스키마 생성

1. Supabase 대시보드에서 `SQL Editor` 클릭
2. 좌측 메뉴에서 `+ New Query` 클릭
3. `backend/schema.sql` 파일의 전체 내용 복사
4. 붙여넣고 **RUN** 버튼 클릭
5. 모든 테이블이 생성되었는지 확인

---

## 4단계: 환경변수 설정

### `.env.local` 파일 생성 (backend 디렉토리에)

```bash
cd backend
cp .env.example .env.local
```

`.env.local` 파일 편집:
```
SUPABASE_URL=https://xxxxx.supabase.co
SUPABASE_ANON_KEY=your_anon_key_here
SUPABASE_SERVICE_ROLE_KEY=your_service_role_key_here
```

⚠️ **주의**: `.env.local`을 `.gitignore`에 추가하여 커밋 방지

---

## 5단계: 데이터 적재

### 패키지 설치
```bash
cd backend
npm install
```

### 초기 데이터 동기화
```bash
npm run sync
```

프로세스:
1. ✅ Pokemon 세트 정보 다운로드 및 저장
2. ✅ 모든 카드 데이터 다운로드 및 저장
3. ✅ 동기화 로그 기록

---

## 6단계: 프론트엔드 Supabase 클라이언트 설정

### 의존성 설치 (frontend 디렉토리)
```bash
npm install @supabase/supabase-js
```

### `src/lib/supabase.js` 생성
```javascript
import { createClient } from '@supabase/supabase-js';

const SUPABASE_URL = import.meta.env.VITE_SUPABASE_URL;
const SUPABASE_ANON_KEY = import.meta.env.VITE_SUPABASE_ANON_KEY;

export const supabase = createClient(SUPABASE_URL, SUPABASE_ANON_KEY);
```

### `.env.local` 설정 (frontend 디렉토리)
```
VITE_SUPABASE_URL=https://xxxxx.supabase.co
VITE_SUPABASE_ANON_KEY=your_anon_key_here
```

---

## 7단계: 테스트 (선택사항)

### Supabase에서 데이터 확인
1. `SQL Editor` → `New Query`
2. 쿼리 실행:
```sql
SELECT COUNT(*) as total_cards FROM pokemon_cards;
SELECT COUNT(*) as total_sets FROM pokemon_sets;
```

---

## ✅ 완료!

이제 Supabase 백엔드 설정이 완료되었습니다.
다음: 프론트엔드에서 Supabase와 통신하는 인증 및 카드 조회 기능 구현
