---
name: github-push
description: >-
  Handles pushing code to GitHub for repository https://github.com/dkskdjffj6-sys/personal_app.
  Activate whenever the user says "깃허브에 올려줘", "깃헙에 작업한거 올려줘", "github에 푸시해줘", or similar requests.
  CRITICAL: Never push immediately. Always ask the confirmation question first: "현재까지 작업한 내용 깃허브에 올리시겠습니까?".
---

# GitHub Push Workflow Skill

사용자가 깃허브 업로드를 요청했을 때 안전하게 사전 확인을 거친 후 작업을 진행하기 위한 프로젝트 전용 스킬입니다.

- **대상 저장소 (Repository)**: `https://github.com/dkskdjffj6-sys/personal_app`
- **기본 브랜치**: `main`

---

## 🛑 핵심 필수 규칙: 사전 재확인 (Confirmation Gate)

사용자가 **"깃허브에 올려줘"**, **"깃헙에 작업한거 올려줘"** 등의 요청을 하면, **절대로 커맨드를 즉시 실행하여 푸시하지 마십시오.**

반드시 아래와 같이 사용자에게 되묻고 선택지를 제시해야 합니다:

> **"현재까지 작업한 내용 깃허브에 올리시겠습니까?"**

### 선택지 구성 (ask_question 도구 또는 번호 매김 활용)
1. **(Recommended) 예, 현재 변경 사항을 커밋하고 깃허브에 올립니다.**
2. **아니오, 취소하고 로컬에만 유지합니다.**
3. **변경 내역(git status / diff)을 먼저 확인한 뒤 결정하겠습니다.**

---

## 🚀 사용자 승인 시 실행 절차 (Execution Steps)

사용자가 승인(1번 선택 등)한 경우에만 아래 절차를 차례대로 실행합니다:

### Step 1: Git 저장소 초기화 및 Remote 연결 확인
현재 디렉터리에 `.git`이 없으면 초기화하고 원격 저장소를 연결합니다:
```powershell
if (-not (Test-Path .git)) {
    git init
    git branch -M main
    git remote add origin https://github.com/dkskdjffj6-sys/personal_app.git
}
```
이미 `.git`이 있는 경우 원격 저장소 URL이 올바른지 확인합니다:
```powershell
git remote get-url origin
```

### Step 2: 변경 사항 스테이징 및 커밋
- 민감한 임시 파일이나 빌드 산출물이 `.gitignore`에 포함되어 있는지 확인합니다.
- 명확하고 의미 있는 커밋 메시지를 작성합니다:
```powershell
git add .
git commit -m "feat: <이번에 완료한 작업 내용 간략 요약>"
```

### Step 3: 원격 저장소 푸시
```powershell
git push -u origin main
```

### Step 4: 결과 보고
- 푸시 완료 후 커밋 해시와 저장소 링크([https://github.com/dkskdjffj6-sys/personal_app](https://github.com/dkskdjffj6-sys/personal_app))를 사용자에게 안내합니다.
- `docs/PRD.md`의 제출 커밋 칸에 해당 커밋 해시를 기록할 수 있도록 제안합니다.

---

## 🚫 사용자 거절 / 취소 시
- 사용자가 "아니오"를 선택하면 git 명령을 실행하지 않고 작업을 즉시 중단하며 `"깃허브 업로드를 취소했습니다. 현재 작업 내용은 로컬에 안전하게 보관되어 있습니다."`라고 안내합니다.
