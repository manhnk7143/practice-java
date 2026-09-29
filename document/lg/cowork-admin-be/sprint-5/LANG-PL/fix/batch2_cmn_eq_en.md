# Lô 2 — `tbl_cmn_code_lang` — copy nguyên `en` dù gốc tiếng Hàn (554 dòng, trừ `COUNTRY`)

> **Trạng thái (16/09):** ✅ đã chạy 15/09 — 554/554 khớp DB (đối chiếu DB 16/09 bằng hash từng dòng).

> **Quy tắc ko = en → pl = en (không dịch)**: 2 dòng `CODE_DESC` có `desc_ko` = `desc_en` giữ nguyên `en`: `LLMMDLPARAM/11`, `SUBCATEGORY/KL_VARIATION` (đánh dấu `_(= en)_`).

> Dịch từ `ko` (gốc), đối chiếu `en`. `pl hiện tại` = `en` (chưa dịch).
> `CODE_DESC`: chỉ update khi dòng đang có `desc_pl` (tiếng Anh/thay-từ) — 408 dòng; dòng `desc_pl` rỗng/NULL giữ nguyên (đánh dấu `–`).
> Chỗ `en` sai/thiếu, dịch theo `ko`: `METERINGZONE/ZZ` (en = `ZZ`), `NODESTAT/NEW` (en = `test`), `KLBATCHPERID/W` (desc en = `Month`, ko = tuần), `DLPDPLYSTTS/UNKNOWN` (ko = không phản hồi), `ROUTE_ST_TP/0101` (desc pl cũ = `OpenAI Embedding based`, ko = theo đặc tính model).
> Khôi phục key bị dịch hỏng: `LLMEVALTP/LLMEVALTP37` desc `llm.ops.ocena.…` → `llm.ops.eval.LLMEVALTP37`; xoá rác `Tłumaczenie` ở `PROXYANNOT/ZZ`.
> Nhóm `en` viết HOA (`RUNSTSTYPE`, `INFERRUNRST`, `INFSVCDPLRES`, `TRACE_STATUS`, `SPAN_CTGR`) giữ HOA trong `pl`.
> Viết tắt thứ trong tuần theo chuẩn PL: `pon. wt. śr. czw. pt. sob. niedz.` — lưu ý `DAYOFWEEK` 0 = Chủ nhật, `WEEK`/`WEEKCODE` 0 = Thứ hai (theo đúng `ko`).

## Bảng đối chiếu

| CODE_TYPE | CODE_ID | ko | en (= pl hiện tại) | **pl mới** | desc_pl hiện tại | **desc_pl mới** |
|---|---|---|---|---|---|---|
| `ACTION` | `START` | 시작 | Start | **Start** | – | – |
| `ACTION` | `STOP` | 중지 | Stop | **Zatrzymaj** | – | – |
| `ANLYENVSTAT` | `RENEW` | 재요청 | Retry | **Ponów** | Retry | **Ponów** |
| `ANLYENVSTAT` | `PREPARE` | 준비중 | Prepare | **Przygotowywanie** | Prepare | **Przygotowywanie** |
| `ANLYENVSTAT` | `MAKE` | 처리중 | Make | **Przetwarzanie** | Make | **Przetwarzanie** |
| `ANLYENVSTAT` | `READY` | 정지 | Ready | **Gotowe** | Ready | **Gotowe** |
| `ANLYENVSTAT` | `UNKNOWN` | 연동실패 | Unknown | **Nieznany** | – | – |
| `ANLYPROC` | `ZZ` | M_분석프로세스 | M_AnalysisProcess | **M_Proces analizy** | Analiza Proces | **Proces analizy** |
| `ANLYPROC` | `01` | 분석 | Planning | **Planowanie** | Planning | **Planowanie** |
| `ANLYPROC` | `02` | AI모델링 | AI Modeling | **Modelowanie AI** | AI Modeling | **Modelowanie AI** |
| `ANLYPROC` | `03` | 설계 | Design | **Projektowanie** | System Design | **Projektowanie systemu** |
| `ANLYPROC` | `05` | 테스트 | Test | **Test** | Test | **Test** |
| `ANLYPROC` | `21` | 분석목표수립 | Planning | **Planowanie** | Planning | **Planowanie** |
| `ANLYPROC` | `23` | 탐색적 데이터분석 | EDA | **EDA** | Exploratory Dane Analiza | **Eksploracyjna analiza danych** |
| `ANLYPROC` | `24` | 모델링 검증/평가 | Modeling | **Modelowanie** | Modeling & Walidacja | **Modelowanie i walidacja** |
| `ANLYPROC` | `25` | 최종보고서 작성 및 보고 | Wrap-up | **Podsumowanie** | Wrap-up | **Podsumowanie** |
| `APRVHISTTYPE` | `AC` | 활성화 | Activate | **Aktywacja** | – | – |
| `APRVHISTTYPE` | `MD` | 변경 | Modified | **Zmieniono** | Modified | **Zmieniono** |
| `APRVHISTTYPE` | `DA` | 비활성화 | Disabled | **Dezaktywacja** | – | – |
| `APRVHISTTYPE` | `RM` | 삭제 | Removed | **Usunięto** | Removed | **Usunięto** |
| `APRVREQSTAT` | `AR` | 승인 | Approved | **Zatwierdzono** | – | – |
| `APRVRHISTYPE` | `RM` | 삭제 | Removed | **Usunięto** | Removed | **Usunięto** |
| `APRVTARGET` | `TF` | 이관 | Tranfer | **Przeniesienie** | – | – |
| `APRVTASK` | `01` | 변경 | Modify | **Zmiana** | – | – |
| `APRVUSEYN` | `N` | 미사용 | Unused | **Nieużywane** | Not Used | **Nieużywane** |
| `ATFTDPLYTP` | `S` | 스테이징 배포 | Staging | **Staging** | Staging | **Staging** |
| `ATFT_TYPE` | `EXMCP` | 외부 MCP | Ext. MCP | **Zewn. MCP** | Ext. MCP | **Zewn. MCP** |
| `BATCHTY` | `EMAIL` | 메일 보내기 | Send email | **Wyślij e-mail** | Send email | **Wyślij e-mail** |
| `BUSINESSTY` | `ZZ` | 업무유형 | Types of work | **Typ biznesowy** | – | – |
| `CATEGORY` | `COMMON` | 공통 | COMMON | **Wspólne** | – | – |
| `CATEGORY` | `CLUSTER` | 클러스터 | Cluster | **Klaster** | – | – |
| `CATEGORY` | `UNITMODEL` | 단위모델 | Unitmodel | **Model jednostkowy** | – | – |
| `COMP` | `LGE` | LG 전자 | LG Electronics | **LG Electronics** | – | – |
| `COMP` | `LGC` | LG 화학 | LG Chem | **LG Chem** | – | – |
| `COMP` | `LHA` | LG 하우시스 | LG Hausys | **LG Hausys** | LG Hausys | **LG Hausys** |
| `COMP` | `LSP` | LG 사이언스파크 | LG Science Park | **LG Science Park** | LG Science Park | **LG Science Park** |
| `CONFIGKEY` | `auth.mfa.required.yn` | MFA 필수 적용 여부 | MFA Required | **Wymagane MFA** | – | – |
| `CONFIGKEY` | `loginpage.custom.url` | 커스텀 로그인 페이지 URL | Custom Login page URL | **URL niestandardowej strony logowania** | – | – |
| `DATACLSF` | `02` | 언어사전 | Text | **Tekst** | Text | **Tekst** |
| `DATACLSF` | `03` | 음성 | Voice | **Głos** | Voice | **Głos** |
| `DATACLSF` | `04` | 영상 | Video | **Wideo** | Video | **Wideo** |
| `DATACLSF` | `05` | 신호 | Signal | **Sygnał** | Signal | **Sygnał** |
| `DATACLSF` | `06` | 테이블 | Table | **Tabela** | Table | **Tabela** |
| `DATACLSF` | `99` | 기타 | Etc. | **Inne** | Etc. | **Inne** |
| `DATACLSF` | `97` | 학습 - LLM | Fine Tuning - LLM | **Dostrajanie – LLM** | Text (LLM) | **Tekst (LLM)** |
| `DATACLSF` | `93` | 학습 - Embedding&Reranker | Fine Tuning - Embedding&Reranker | **Dostrajanie – Embedding&Reranker** | Text (Embedding&Reranker) | **Tekst (Embedding&Reranker)** |
| `DATAMETA` | `DATAMETA0101` | 학습 | Train | **Trenowanie** | Train | **Trenowanie** |
| `DATAMETA` | `DATAMETA0201` | 범용 | General | **Ogólne** | General | **Ogólne** |
| `DATAMETA` | `DATAMETA0202` | 금융 | Finance | **Finanse** | Finance | **Finanse** |
| `DATAMETA` | `DATAMETA0203` | 교육 | Education | **Edukacja** | Education | **Edukacja** |
| `DATAMETATP` | `DATAMETATP01` | 용도 | Purpose | **Przeznaczenie** | Purpose | **Przeznaczenie** |
| `DATAMETATP` | `DATAMETATP02` | 도메인 | Domain | **Domena** | Domain | **Domena** |
| `DATAREG` | `ZZ` | M_데이터등록방법 | DataRegistrationMethod | **M_Metoda rejestracji danych** | DataRegistrationMethod | **Metoda rejestracji danych** |
| `DATASTATUS` | `ZZ` | M_데이터셋상태 | DataSetStatus | **M_Status zbioru danych** | DataSetStatus | **Status zbioru danych** |
| `DATASYNTHTP` | `DATASYNTHTP01` | 문서 기반 | Document-based | **Na podstawie dokumentów** | Document-based | **Na podstawie dokumentów** |
| `DATASYNTHTP` | `DATASYNTHTP02` | 데이터 기반 | Data-based | **Na podstawie danych** | Data-based | **Na podstawie danych** |
| `DATASYTHSTAT` | `DATASYTHSTAT02` | 실행중 | Synthesizing | **Syntetyzowanie** | Synthesizing | **Syntetyzowanie** |
| `DATASYTHSTAT` | `DATASYTHSTAT04` | 실행완료 | Synthesized | **Zsyntetyzowano** | Synthesized | **Zsyntetyzowano** |
| `DATASYTHSTEP` | `DATASYTHSTEP02` | Context 생성 | Context Generated | **Wygenerowano kontekst** | Context Generated | **Wygenerowano kontekst** |
| `DATASYTHSTEP` | `DATASYTHSTEP03` | Context 필터링 | Context Filtered | **Przefiltrowano kontekst** | Context Filtered | **Przefiltrowano kontekst** |
| `DATASYTHSTEP` | `DATASYTHSTEP07` | 품질 검사 | Quality Evaluated | **Oceniono jakość** | Quality Evaluated | **Oceniono jakość** |
| `DATATP` | `ZZ` | M_데이터타입 | DATA TYPE | **M_Typ danych** | DATA TYPE | **Typ danych** |
| `DATATP` | `01` | 정형 | Structured | **Strukturalne** | Structured | **Strukturalne** |
| `DATATP` | `02` | 비정형 | Unstructured | **Niestrukturalne** | Unstructured | **Niestrukturalne** |
| `DATATP` | `99` | 기타 | Etc. | **Inne** | Etc. | **Inne** |
| `DAYOFWEEK` | `ZZ` | 요일 (축약) | DayOfWeek (Abbr.) | **Dzień tygodnia (skrót)** | Dzień of Week - Abbreviated wersja | **Dzień tygodnia – wersja skrócona** |
| `DAYOFWEEK` | `0` | 일 | Sun | **niedz.** | Sunday | **Niedziela** |
| `DAYOFWEEK` | `1` | 월 | Mon | **pon.** | Monday | **Poniedziałek** |
| `DAYOFWEEK` | `2` | 화 | Tue | **wt.** | Tuesday | **Wtorek** |
| `DAYOFWEEK` | `3` | 수 | Wed | **śr.** | Wednesday | **Środa** |
| `DAYOFWEEK` | `4` | 목 | Thu | **czw.** | Thursday | **Czwartek** |
| `DAYOFWEEK` | `5` | 금 | Fri | **pt.** | Friday | **Piątek** |
| `DAYOFWEEK` | `6` | 토 | Sat | **sob.** | Saturday | **Sobota** |
| `DEPLOY_MODEL` | `TENSOR` | 일반 모델 | Regular Model | **Model standardowy** | Tensorflow | **Tensorflow** |
| `DEPLOY_MODEL` | `TENSORRT` | 경량화 모델 | Converted Model | **Model skonwertowany** | TensorRT | **TensorRT** |
| `DEVENVTP` | `SERVING` | 서빙 | Serving | **Serving** | Serving | **Serving** |
| `DLPDPLYSTTS` | `RENEW` | 재요청 | Retry | **Ponów** | Retry | **Ponów** |
| `DLPDPLYSTTS` | `PREPARE` | 준비중 | Prepare | **Przygotowywanie** | Prepare | **Przygotowywanie** |
| `DLPDPLYSTTS` | `MAKE` | 처리중 | Make | **Przetwarzanie** | Make | **Przetwarzanie** |
| `DLPDPLYSTTS` | `READY` | 정지 | Ready | **Gotowe** | Ready | **Gotowe** |
| `DLPDPLYSTTS` | `UNKNOWN` | 응답없음 | Unknown | **Brak odpowiedzi** | Unknown | **Brak odpowiedzi** |
| `DLPJOB` | `HVD_EVA` | Horovod-평가 | Horovod-Evaluation | **Horovod – ocena** | Horovod-Evaluation | **Horovod – ocena** |
| `DLPJOB` | `HVD_USER` | Horovod-사용자정의 | Horovod-User defined | **Horovod – zdefiniowane przez użytkownika** | Horovod-User defined | **Horovod – zdefiniowane przez użytkownika** |
| `DLPJOB` | `PRE` | 전처리 | Prepocessing | **Przetwarzanie wstępne** | Prepocessing | **Przetwarzanie wstępne** |
| `DLPJOB` | `HVD` | Horovod-학습&검증 | Horovod | **Horovod** | – | – |
| `DLPJOB` | `CVT` | 모델변환 | Model Conversion | **Konwersja modelu** | Model Conversion(Optimization) | **Konwersja modelu (optymalizacja)** |
| `DLPJOBSTAS` | `04` | 생성중 | Creating | **Tworzenie** | Creating | **Tworzenie zasobów do trenowania** |
| `DLPJOBSTAS` | `05` | 자동중지 | AutoStop | **Automatyczne zatrzymanie** | Stop automatically for limit czasu | **Zatrzymano automatycznie z powodu przekroczenia limitu czasu** |
| `DLPNODETP` | `ALL` | 범용 | General | **Ogólne** | General | **Ogólne** |
| `DLPNODETP` | `INFRA` | 인프라 | Infrastructure | **Infrastruktura** | Infrastructure | **Infrastruktura** |
| `DLPPOOLTP` | `default` | 기본 | Default | **Domyślny** | Default | **Domyślny** |
| `DLPPRJSTTS` | `CREING` | 생성중 | On Creating | **Tworzenie** | – | – |
| `DLPPRJSTTS` | `UPDING` | 수정중 | On Updating | **Aktualizowanie** | – | – |
| `DLPPRJSTTS` | `DELING` | 삭제중 | On Deleting | **Usuwanie** | – | – |
| `DLPPRJSTTS` | `APRV` | 승인진행중 | To be approved | **Oczekuje na zatwierdzenie** | – | – |
| `ERRTRAIN` | `ERRTRAIN001` | Caffe log 미생성 | Caffe log Not Generated | **Nie wygenerowano logu Caffe** | Błąd During Learning | **Błąd podczas trenowania** |
| `ERRTRAIN` | `ERRTRAIN006` | 디스크 용량 부족 | Insufficient Disk Space | **Za mało miejsca na dysku** | Błąd During Learning | **Błąd podczas trenowania** |
| `EVAL01` | `EVAL01003` | 평가중 | Evaluating | **Ocenianie** | – | – |
| `EVAL01` | `EVAL01004` | 평가완료 | Evaluated | **Oceniono** | – | – |
| `EVAL01` | `EVAL01008` | 모델확정 | Confirmed | **Potwierdzono model** | – | – |
| `EVAL02` | `02` | 완료로그미생성 | No finishied log | **Brak logu zakończenia** | No finishied log | **Brak logu zakończenia** |
| `EVAL02` | `04` | 모델저장오류 | Errors on model saving | **Błąd zapisu modelu** | Errors on model saving | **Błąd zapisu modelu** |
| `EVAL02` | `07` | 결과집계오류 | Errors on summarizing | **Błąd agregacji wyników** | Errors on summarizing | **Błąd agregacji wyników** |
| `EVALLBCOL` | `EVALLBCOL01` | 모델 | Model | **Model** | Model | **Model** |
| `EVALLBCOL` | `EVALLBCOL03` | Foundation 모델 | Foundation Model | **Model Foundation** | Foundation Model | **Model Foundation** |
| `EVALLBCOL` | `EVALLBCOL06` | 벤치마크 평균 | Benchmark Average | **Średnia benchmarków** | Benchmark Average | **Średnia benchmarków** |
| `EVALPRESET` | `EVALPRESET01` | E5 계열 | E5 Series | **Seria E5** | E5 Series | **Seria E5** |
| `EVENT_ACTION` | `RETRIEVE` | 조회 | Retrieve | **Odczyt** | Retrieve | **Odczyt listy/szczegółów** |
| `EVENT_ACTION` | `START` | 시작 | Start | **Start** | Start | **Start** |
| `EVENT_ACTION` | `STOP` | 중지 | Stop | **Zatrzymanie** | Stop | **Zatrzymanie** |
| `EVENT_ACTION` | `CONVERT` | 변환 | Convert | **Konwersja** | Convert | **Konwersja** |
| `EVENT_ACTION` | `EXPIRE` | 만료 | Expire | **Wygaśnięcie** | Expire | **Wygaśnięcie** |
| `EVENT_ACTION` | `DETECT` | 탐지 | Detect | **Wykrycie** | Detect DataDrfit | **Wykrycie dryfu danych** |
| `EVENT_ACTION` | `TRAIN` | 학습실행 | Train | **Trenowanie** | Train | **Trenowanie** |
| `EVENT_ACTION` | `AUTOSCALE` | 오토스케일링 | Autoscale | **Autoskalowanie** | Autoscale | **Autoskalowanie** |
| `EVENT_ACTION` | `LATENCY_BREACH` | 응답지연 임계 초과 | Response Latency Threshold Exceeded | **Przekroczono próg opóźnienia odpowiedzi** | Response Latency Threshold Exceeded | **Przekroczono próg opóźnienia odpowiedzi** |
| `EVENT_ACTION` | `LATENCY_RECOVERED` | 응답지연 정상 복구 | Response Latency Recovered | **Opóźnienie odpowiedzi wróciło do normy** | Response Latency Recovered | **Opóźnienie odpowiedzi wróciło do normy** |
| `EVENT_ACTION` | `ERROR_BREACH` | 오류율 임계 초과 | Error Rate Threshold Exceeded | **Przekroczono próg wskaźnika błędów** | Error Rate Threshold Exceeded | **Przekroczono próg wskaźnika błędów** |
| `EVENT_ACTION` | `ERROR_RECOVERED` | 오류율 정상 복구 | Error Rate Recovered | **Wskaźnik błędów wrócił do normy** | Error Rate Recovered | **Wskaźnik błędów wrócił do normy** |
| `EVENT_ACTION` | `TOKEN_BREACH` | 토큰 급증 감지 | Token Surge Detected | **Wykryto gwałtowny wzrost tokenów** | Token Surge Detected | **Wykryto gwałtowny wzrost tokenów** |
| `EVENT_ACTION` | `TOKEN_RECOVERED` | 토큰 급증 해소 | Token Surge Cleared | **Wzrost tokenów ustąpił** | Token Surge Cleared | **Wzrost tokenów ustąpił** |
| `EVENT_ACTION` | `GPU_BREACH` | GPU 사용률 임계 초과 | GPU Usage Threshold Exceeded | **Przekroczono próg użycia GPU** | GPU Usage Threshold Exceeded | **Przekroczono próg użycia GPU** |
| `EVENT_ACTION` | `GPU_RECOVERED` | GPU 사용률 정상 복구 | GPU Usage Recovered | **Użycie GPU wróciło do normy** | GPU Usage Recovered | **Użycie GPU wróciło do normy** |
| `EVENT_ACTION` | `CPU_BREACH` | CPU 사용률 임계 초과 | CPU Usage Threshold Exceeded | **Przekroczono próg użycia CPU** | CPU Usage Threshold Exceeded | **Przekroczono próg użycia CPU** |
| `EVENT_ACTION` | `CPU_RECOVERED` | CPU 사용률 정상 복구 | CPU Usage Recovered | **Użycie CPU wróciło do normy** | CPU Usage Recovered | **Użycie CPU wróciło do normy** |
| `EVENT_ACTION` | `MEMORY_BREACH` | 메모리 사용률 임계 초과 | Memory Usage Threshold Exceeded | **Przekroczono próg użycia pamięci** | Memory Usage Threshold Exceeded | **Przekroczono próg użycia pamięci** |
| `EVENT_ACTION` | `MEMORY_RECOVERED` | 메모리 사용률 정상 복구 | Memory Usage Recovered | **Użycie pamięci wróciło do normy** | Memory Usage Recovered | **Użycie pamięci wróciło do normy** |
| `EVENT_LEVEL` | `DEBUG` | 디버깅 | Debugging | **Debugowanie** | Debugging | **Debugowanie** |
| `EVENT_SOURCE` | `MODELTRAIN` | 파인튜닝 | Fine Tuning | **Dostrajanie** | – | – |
| `EVENT_SOURCE` | `UNITMODEL` | 단위모델 | Unitmodel | **Model jednostkowy** | Unitmodel | **Model jednostkowy** |
| `EVENT_SOURCE` | `TESTING` | 모델테스트 | Testing | **Testowanie** | Testing | **Testowanie** |
| `EVENT_SOURCE` | `SECURITY` | 인증/보안 | Security | **Bezpieczeństwo** | Security | **Bezpieczeństwo** |
| `EVENT_SOURCE` | `TRAINDEVATFT` | Custom Lab 모델 | Custom Lab Model | **Model Custom Lab** | – | – |
| `EVENT_SOURCE` | `NOTIFICATION` | 알림 | Notification | **Powiadomienie** | Notification | **Powiadomienie** |
| `EVENT_SOURCE` | `REUSABLE` | 리유저블모델링 | Reusable Modeling | **Modelowanie wielokrotnego użytku** | Reusable Modeling | **Modelowanie wielokrotnego użytku** |
| `EVENT_SOURCE` | `VISION` | 비전 | Vision | **Wizja** | Vision | **Wizja** |
| `EVENT_SOURCE` | `DRIFT` | 데이터 드리프트 | DateDrift | **Dryf danych** | DateDrift | **Dryf danych** |
| `EVENT_SOURCE` | `STAGESERVING` | Operation - 스테이지 | Stage Serving | **Serving – Stage** | Stage Serving | **Serving – Stage** |
| `EVENT_SOURCE` | `SERVINGSTATUS` | Operation - 운영 서비스 상태 | Serving Status | **Status Serving** | Serving Status | **Status Serving** |
| `EVENT_TYPE` | `ALERT` | 경고알림 | Alert | **Alert** | Alert | **Alert** |
| `EVTPROSTTS` | `02` | 접수 | Receipt | **Przyjęto** | Receipt | **Przyjęto** |
| `EXPRSVCTP` | `VIEW` | 상세조회 | Inquiry of details | **Podgląd szczegółów** | Inquiry of details | **Podgląd szczegółów** |
| `FAQTY` | `LOGIN` | 로그인 | login | **Logowanie** | login | **Logowanie** |
| `FAQTY` | `ETC` | 기타 | Etc | **Inne** | Etc | **Inne** |
| `FILEHASHSTAT` | `FILEHASHSTAT01` | 생성중 | Creating | **Tworzenie** | Creating | **Generowanie hasha** |
| `FTCTGR` | `PRIVACY` | 개인정보 | Privacy | **Dane osobowe** | – | – |
| `FTCTGR` | `SECURITY` | 기밀정보 | Security | **Informacje poufne** | – | – |
| `FTMTYPE` | `REGEXP` | 정규표현식 | Regular Expression | **Wyrażenie regularne** | – | – |
| `GEN_FLW_TYPE` | `2` | 상품기획 | Product planning | **Planowanie produktu** | Product planning | **Planowanie produktu** |
| `GEN_FLW_TYPE` | `3` | 마케팅/영업 | Marketing/Sales | **Marketing/Sprzedaż** | Marketing/Sales | **Marketing/Sprzedaż** |
| `GEN_FLW_TYPE` | `5` | 인사/총무 | Personnel/General Affairs | **HR/Administracja** | Personnel/General Affairs | **HR/Administracja** |
| `IMG01` | `IMG01001` | 학습용 | For Learning | **Do trenowania** | Obraz typ when re-learning - For learning | **Typ obrazu przy ponownym trenowaniu – do trenowania** |
| `IMG01` | `IMG01002` | 검증용 | For Verification | **Do walidacji** | Obraz typ when re-learning - For verification podczas learning | **Typ obrazu przy ponownym trenowaniu – do walidacji w trakcie trenowania** |
| `IMGMAPINFO` | `DEFAULT` | 기본 | Default | **Domyślny** | Default | **Domyślny** |
| `IMGMAPINFO` | `VLLM_DEFAULT` | vLLM 기본 | vLLM Default | **Domyślny vLLM** | vLLM Default | **Domyślny vLLM** |
| `IMGMAPINFO` | `TEI_DEFAULT` | TEI 기본 | TEI Default | **Domyślny TEI** | TEI Default | **Domyślny TEI** |
| `IMGMAPINFO` | `KEYLOOK_DEFAULT` | Keylook 기본 | Keylook Default | **Domyślny Keylook** | Keylook Default | **Domyślny Keylook** |
| `IMGMAPINFO` | `EMBEDDING_RERANKER_DEFAULT` | Embedding/Reranker 기본 | Embedding/Reranker Default | **Domyślny Embedding/Reranker** | Embedding/Reranker Default | **Domyślny Embedding/Reranker** |
| `IMGTY` | `ZZ` | 이미지구분 | ImageType | **Typ obrazu** | ImageType | **Typ obrazu** |
| `IMGTY` | `CUSTM` | 커스텀(시스템) | custom(system) | **Niestandardowy (system)** | custom(system) | **Niestandardowy (system)** |
| `IMGUSG` | `ALL` | 범용 | General | **Ogólne** | General | **Ogólne** |
| `IMGUSG` | `PRD` | 운영 | Operation | **Produkcja** | Operation | **Produkcja** |
| `IMPCLASS` | `ZZ` | M_이슈중요도 | Importance | **M_Ważność problemu** | – | – |
| `IMPCLASS` | `01` | 상 | High | **Wysoka** | – | – |
| `IMPCLASS` | `02` | 중 | Middle | **Średnia** | – | – |
| `IMPCLASS` | `03` | 하 | Low | **Niska** | – | – |
| `IMPEX_TYPE` | `IMPORT` | 가져오기 | Import | **Import** | – | – |
| `INDUSTRYCLAS` | `ZZ` | 산업구분 | Industry division | **Branża** | Industry division | **Branża** |
| `INDUSTRYCLAS` | `01` | 전자 | Electronic | **Elektronika** | Electronic | **Elektronika** |
| `INDUSTRYCLAS` | `03` | 금융 | Finance | **Finanse** | Finance | **Finanse** |
| `INDUSTRYCLAS` | `04` | 제조 | Manufacturing | **Produkcja** | Manufacturing | **Produkcja** |
| `INDUSTRYCLAS` | `06` | 물류 | Logistics | **Logistyka** | Logistics | **Logistyka** |
| `INDUSTRYCLAS` | `07` | 유통 | Distribution | **Dystrybucja** | Distribution | **Dystrybucja** |
| `INDUSTRYCLAS` | `08` | 통신 | Communication | **Telekomunikacja** | Communication | **Telekomunikacja** |
| `INDUSTRYCLAS` | `09` | 화학 | Chemistry | **Chemia** | Chemistry | **Chemia** |
| `INDUSTRYCLAS` | `10` | 교통 | Transportation | **Transport** | Transportation | **Transport** |
| `INDUSTRYCLAS` | `99` | 기타 | Etc. | **Inne** | Etc. | **Inne** |
| `INFERENVSTAT` | `RENEW` | 재요청 | Retry | **Ponów** | Retry | **Ponów** |
| `INFERENVSTAT` | `PREPARE` | 준비중 | Prepare | **Przygotowywanie** | Prepare | **Przygotowywanie** |
| `INFERENVSTAT` | `MAKE` | 처리중 | Make | **Przetwarzanie** | Make | **Przetwarzanie** |
| `INFERENVSTAT` | `READY` | 정지 | Ready | **Gotowe** | Ready | **Gotowe** |
| `INFERMODSTAT` | `SUCCESS` | 생성중 | Creating | **Tworzenie** | SUCCESS | **Tworzenie** |
| `INFERMODSTAT` | `IMPORTING` | 임포트중 | Importing | **Importowanie** | IMPORTING | **Importowanie** |
| `INFERRUNRST` | `SUCCESS` | 성공 | SUCCESS | **SUKCES** | SUCCESS | **SUKCES** |
| `INFERRUNRST` | `ERROR` | 오류 | ERROR | **BŁĄD** | ERROR | **BŁĄD** |
| `INFERRUNRST` | `PASS` | 미실행 | PASS | **POMINIĘTO** | PASS | **POMINIĘTO** |
| `INFERRUNRST` | `PROCESS` | 진행중 | PROCESS | **W TOKU** | PROCESS | **W TOKU** |
| `INFERRUNRST` | `START` | 시작 | START | **START** | START | **START** |
| `INFERRUNRST` | `FAIL` | 실패 | FAIL | **NIEPOWODZENIE** | FAIL | **NIEPOWODZENIE** |
| `INFSCHSTAT` | `04` | 생성중 | Creating | **Tworzenie** | Creating | **Tworzenie zasobów do trenowania** |
| `INFSCHSTAT` | `05` | 자동중지 | AutoStop | **Automatyczne zatrzymanie** | Zatrzymano automatically for limit czasu | **Zatrzymano automatycznie z powodu przekroczenia limitu czasu** |
| `INFSVCDPLRES` | `SUCCESS` | 성공 | SUCCESS | **SUKCES** | – | – |
| `INFSVCDPLRES` | `FAIL` | 실패 | FAIL | **NIEPOWODZENIE** | – | – |
| `INFSVCDPLRES` | `CANCEL` | 취소 | CANCEL | **ANULOWANO** | – | – |
| `INFSVCDPLRES` | `START` | 시작 | START | **START** | – | – |
| `INFTOPOSPRD` | `NOT_SET` | 미설정 | Not Set | **Nieustawione** | – | – |
| `INFTOPOSPRD` | `SCHEDULE_ANYWAY` | Soft 모드 | Soft Mode | **Tryb Soft** | Replicas are distributed as evenly as possible; however, if perfect balance is not feasible due to zasób constraints lub other factors, the wdrożenie proceeds z the specified liczba of replicas podczas minimizing the imbalance in replica counts across nodes | **Repliki są rozmieszczane możliwie równomiernie; jeśli jednak pełne wyrównanie nie jest możliwe z powodu ograniczeń zasobów lub innych czynników, wdrożenie wskazanej liczby replik jest kontynuowane przy minimalizacji różnic w liczbie replik między węzłami** |
| `INFTOPOSPRD` | `DO_NOT_SCHEDULE` | Strict 모드 | Strict Mode | **Tryb Strict** | When the distribution constraints nie może być met i even distribution is impossible, no further scheduling of replicas will occur | **Gdy warunki rozproszenia nie mogą zostać spełnione i równomierne rozmieszczenie jest niemożliwe, kolejne repliki nie są wdrażane** |
| `INFTOPOSPRD` | `ZZ` | 분산 배포 설정 | Topology Spread Constraints | **Ograniczenia rozproszenia topologii** | Ustawienia to control the even distribution of multiple replicas across dostępne nodes w the cluster | **Ustawienia sterujące równomiernym rozmieszczeniem wielu replik na dostępnych węzłach w klastrze** |
| `INSTCATEGORY` | `01` | 범용 | General | **Ogólne** | General-purpose instance grupa | **Grupa instancji ogólnego przeznaczenia** |
| `INSTCATEGORY` | `02` | 컴퓨팅 | Computing | **Obliczeniowe** | Compute-optimised instance grupa | **Grupa instancji zoptymalizowanych obliczeniowo** |
| `INSTCATEGORY` | `05` | 스토리지 | Storage | **Pamięć masowa** | Storage-optimized instance grupa | **Grupa instancji zoptymalizowanych pod kątem pamięci masowej** |
| `ISSUERPOGESS` | `ZZ` | M_이슈진행상태 | Issue status | **M_Status problemu** | Issue status | **Status problemu** |
| `ISSUERPOGESS` | `02` | 진행 | Progress | **W toku** | Issue progress | **Problem w toku** |
| `ISSUERPOGESS` | `03` | 해결 | Resolution | **Rozwiązano** | Issue resolution | **Problem rozwiązany** |
| `ISSUETP` | `ZZ` | M_이슈유형 | IssueType | **M_Typ problemu** | – | – |
| `ISSUETP` | `006` | 의사소통관리 | communication | **Komunikacja** | Communication | **Komunikacja** |
| `ISSUETP` | `010` | 표준화 | standardization | **Standaryzacja** | standardization | **Standaryzacja** |
| `ISSUETP` | `011` | 성능 | performance | **Wydajność** | Performance | **Wydajność** |
| `ISSUETP` | `012` | 하드웨어 | hardware | **Sprzęt** | hardware | **Sprzęt** |
| `ISSUETP` | `013` | 테스트 | test | **Test** | test | **Test** |
| `ISSUETP` | `014` | 기타 | etc | **Inne** | etc | **Inne** |
| `JOBRUNTYPE` | `LL` | JOB 병렬실행 | Parallel | **Równoległe** | Parallel | **Równoległe uruchamianie zadań** |
| `JOBUSAGE` | `TRAIN` | 학습 | Train | **Trenowanie** | Train | **Trenowanie** |
| `JOBUSAGE` | `CVT` | 모델변환 | Model Conversion | **Konwersja modelu** | Model Conversion | **Konwersja modelu** |
| `KLBATCHPERID` | `H` | 시 | hour | **godzina** | hour | **godzina** |
| `KLBATCHPERID` | `W` | 주 | week | **tydzień** | Month | **tydzień** |
| `KLBATCHPERID` | `MW` | 월(특정주) | month_specific_week | **miesiąc (wybrany tydzień)** | Month (specific week) | **Miesiąc (wybrany tydzień)** |
| `KLCHKPROG` | `SOURCE` | 프로그램 | Program | **Program** | Źródło kod provided | **Dostarczony kod źródłowy** |
| `KLDELREQTYPE` | `DIRECT` | 문서삭제 | Direct | **Usunięcie dokumentu** | – | – |
| `KLDELREQTYPE` | `MANUAL` | 메뉴얼문서삭제 | Manual | **Ręczne usunięcie dokumentu** | – | – |
| `KLDELREQTYPE` | `ORIGIN` | 원천문서삭제 | Origin | **Usunięcie dokumentu źródłowego** | – | – |
| `KLDELSTATUS` | `00` | 진행중 | In Progress | **W toku** | – | – |
| `KLDOCATTR` | `ZZ` | 문서수집메타 추가속성 | Doc Collect Meta | **Dodatkowe atrybuty metadanych zbierania dokumentów** | – | – |
| `KLDOCATTR` | `01` | 속성1 | attr1 | **Atrybut 1** | – | – |
| `KLDOCATTR` | `02` | 속성2 | attr2 | **Atrybut 2** | – | – |
| `KLDOCSTATUS` | `C` | 확인 | Check | **Sprawdzono** | Check | **Sprawdzono** |
| `KLDOCSTATUS` | `P` | 미수행 | Not performed | **Niewykonano** | Not performed | **Niewykonano** |
| `KLJOBSTAS` | `04` | 대기중 | Ready | **Oczekiwanie** | Ready | **Oczekiwanie** |
| `KLJOBSTAS` | `05` | 자동중지 | AutoStop | **Automatyczne zatrzymanie** | Stop automatically for limit czasu | **Zatrzymano automatycznie z powodu przekroczenia limitu czasu** |
| `KLLANG` | `kor` | 한국어 | Korean | **Koreański** | – | – |
| `KLLANG` | `eng` | 영어 | English | **Angielski** | – | – |
| `KLLANG` | `zho` | 중국어 | Chinese | **Chiński** | – | – |
| `KLLANG` | `pol` | 폴란드어 | Polish | **Polski** | – | – |
| `KLLANG` | `jpn` | 일본어 | Japanese | **Japoński** | – | – |
| `KLLANG` | `deu` | 독일어 | German | **Niemiecki** | – | – |
| `KLLOADTYPE` | `ALL` | 전체적재 | full_load | **Pełne ładowanie** | Full Load | **Pełne ładowanie** |
| `KLPARCUSTYPE` | `HR` | 구조화 | Structured | **Strukturyzacja** | Structured | **Strukturyzacja** |
| `KLPARCUSTYPE` | `UH` | Parsing + 구조화 | Parsing + Structured | **Parsowanie + strukturyzacja** | Parsing + Structured | **Parsowanie + strukturyzacja** |
| `KLPARPROG` | `SOURCE` | 프로그램 | SOURCE | **Program** | Źródło Kod | **Kod źródłowy** |
| `KLPARSERMETA` | `ZZ` | 파서메타정보 | Parser Meta Info | **Metadane parsera** | Parser Meta Info | **Metadane parsera** |
| `KLPIPELINE01` | `KLPIPELINE01001` | 대기중 | Ready | **Oczekiwanie** | Ready | **Oczekiwanie** |
| `LLMDATACLSF` | `LLMDATACLSF01` | 학습 | Fine Tuning | **Dostrajanie** | – | – |
| `LLMDATASTAT` | `LLMDATASTAT01` | 생성중 | Generating | **Generowanie** | Generating | **Generowanie zbioru danych LLM** |
| `LLMDATASTAT` | `LLMDATASTAT03` | 생성완료 | Generated | **Wygenerowano** | Generated | **Wygenerowano zbiór danych LLM** |
| `LLMDPLYSTAT` | `LLMDPLYSTAT01` | 등록중 | Registering | **Rejestrowanie** | Deploying | **Wdrażanie** |
| `LLMDUPLSTAT` | `LLMDUPLSTAT01` | 복제중 | Duplicating | **Duplikowanie** | Duplicating | **Duplikowanie** |
| `LLMDUPLSTAT` | `LLMDUPLSTAT02` | 복제완료 | Duplicated | **Zduplikowano** | Duplicated | **Zduplikowano** |
| `LLMEVALDATA` | `BUILTIN` | 기본 제공 데이터셋으로 평가 | Built-In Datasets | **Wbudowane zbiory danych** | Evaluate z built-in datasets | **Ocena z użyciem wbudowanych zbiorów danych** |
| `LLMEVALSTAT` | `LLMEVALSTAT02` | 평가중 | Evaluating | **Ocenianie** | Evaluating | **Ocenianie** |
| `LLMEVALSTAT` | `LLMEVALSTAT03` | 평가 완료 | Evaluated | **Oceniono** | Evaluated | **Oceniono** |
| `LLMEVALSTAT` | `LLMEVALSTAT06` | 평가 미대상 | Not Applicable | **Nie dotyczy** | Not Applicable | **Nie dotyczy** |
| `LLMEVALTP` | `LLMEVALTP37` | 금융Flick | Financial Flick | **Flick finansowy** | llm.ops.ocena.LLMEVALTP37 | **llm.ops.eval.LLMEVALTP37** |
| `LLMEVALTPGRP` | `LLMEVALTPGRP04` | 대화능력 | Conversation Skills | **Umiejętności konwersacyjne** | – | – |
| `LLMEVALTPGRP` | `LLMEVALTPGRP06` | 긴 문맥 이해 | Long Context Understanding | **Rozumienie długiego kontekstu** | – | – |
| `LLMEVALTPGRP` | `LLMEVALTPGRP08` | 종합 지식 | General Knowledge | **Wiedza ogólna** | – | – |
| `LLMEVALTPGRP` | `LLMEVALTPGRP09` | 도메인 특화 | Domain-Specific | **Specjalizacja dziedzinowa** | – | – |
| `LLMEVALTPGRP` | `LLMEVALTPGRP10` | 종합 지식 | General Knowledge | **Wiedza ogólna** | – | – |
| `LLMEVALTPGRP` | `LLMEVALTPGRP11` | 도메인 특화 | Domain-Specific | **Specjalizacja dziedzinowa** | – | – |
| `LLMEVALTPGRP` | `LLMEVALTPGRP12` | 도메인 특화 | Domain-specific | **Specjalizacja dziedzinowa** | Sub-items can only be selected on their own, so selecting another ocena item at the same czas will automatically deselect them. | **Podelementy można wybrać wyłącznie samodzielnie; wybranie innego elementu oceny w tym samym czasie spowoduje ich automatyczne odznaczenie.** |
| `LLMEVALTPGRP` | `LLMEVALTPGRP99` | 기타 | Etc | **Inne** | – | – |
| `LLMEXTSTAT` | `LLMEXTSTAT01` | 추출중 | Extracting | **Wyodrębnianie** | Extracting | **Wyodrębnianie zbioru danych LLM** |
| `LLMEXTSTAT` | `LLMEXTSTAT02` | 추출완료 | Extracted | **Wyodrębniono** | Extracted | **Wyodrębniono zbiór danych LLM** |
| `LLMEXTSTAT` | `LLMEXTSTAT05` | 부분성공 | Partially Extracted | **Wyodrębniono częściowo** | Partially Extracted | **Częściowe wyodrębnienie zbioru danych LLM** |
| `LLMHEVALSTAT` | `LLMHEVALSTAT01` | 설정 저장 | Configured | **Skonfigurowano** | Configured | **Skonfigurowano** |
| `LLMHEVALSTAT` | `LLMHEVALSTAT02` | 설정 확정 | Finalized | **Sfinalizowano** | Finalized | **Sfinalizowano** |
| `LLMHEVALSTAT` | `LLMHEVALSTAT03` | 추론 중 | Inferring | **Wnioskowanie** | Inferring | **Wnioskowanie** |
| `LLMHEVALSTAT` | `LLMHEVALSTAT05` | 추론 완료 | Inferred | **Wnioskowanie zakończone** | Inferred | **Wnioskowanie zakończone** |
| `LLMHEVALSTAT` | `LLMHEVALSTAT07` | 평가 중 | Evaluating | **Ocenianie** | Evaluating | **Ocenianie** |
| `LLMHEVALSTAT` | `LLMHEVALSTAT08` | 평가 완료 | Evaluated | **Oceniono** | Evaluated | **Oceniono** |
| `LLMHEVALTGT` | `LLMHEVALTGT01` | LLM 모델 | LLM Model | **Model LLM** | LLM Model | **Model LLM** |
| `LLMHEVMLDTP` | `LLMHEVMLDTP02` | On-Premise 모델 | On-Premise Model | **Model On-Premise** | On-Premise Model | **Model On-Premise** |
| `LLMHEVNFSTAT` | `LLMHEVNFSTAT02` | 실행 중 | Progressing | **W toku** | Progressing | **W toku** |
| `LLMHPGRP` | `LLMHPGRP05` | Embedding 모델 | Embedding Model | **Model Embedding** | Embedding Model | **Model Embedding** |
| `LLMHPGRP` | `LLMHPGRP99` | 기타 | Etc | **Inne** | Uncategorized | **Nieskategoryzowane** |
| `LLMHYPPARAM` | `LLMHYPPARAM_01_6` | LoRA 네트워크의 모듈 rank | Module rank of the LoRA network | **Ranga modułu sieci LoRA** | Module rank of the LoRA network | **Ranga modułu sieci LoRA** |
| `LLMHYPPARAM` | `LLMHYPPARAM_01_8` | LoRA 네트워크의 과적합 방지를 위한 뉴런 제거 비율 | Neuron dropout rate for preventing overfitting in the LoRA network | **Współczynnik dropout neuronów zapobiegający przeuczeniu sieci LoRA** | Neuron dropout rate for preventing overfitting in the LoRA network | **Współczynnik dropout neuronów zapobiegający przeuczeniu sieci LoRA** |
| `LLMHYPPARAM` | `LLMHYPPARAM_02_6` | learning rate 변경 전략 | Strategies for changing learning rate | **Strategia zmiany learning rate** | llm.ops.train.LLMHYPPARAM_02_6 | – |
| `LLMHYPPARAM` | `LLMHYPPARAM_02_20` | 저장되는 체크포인트의 총 개수 | The total amount of checkpoints | **Łączna liczba zapisywanych checkpointów** | llm.ops.train.LLMHYPPARAM_02_20 | – |
| `LLMHYPPARAM` | `LLMHYPPARAM_03_2` | 학습에 사용할 Loss | Loss for train | **Loss używany do trenowania** | llm.ops.train.LLMHYPPARAM_03_2 | – |
| `LLMINFTP` | `LLMINFTP10` | Extraction 모델 vLLM 서버 | Extraction Model vLLM Server | **Serwer vLLM modelu Extraction** | Extraction Model vLLM Server | **Serwer vLLM modelu Extraction** |
| `LLMMDLPARAM` | `14` | 모델이 다음에 올 단어를 선택할 때 고려하는 누적 확률 분포의 상위 경계값. | The upper boundary of the cumulative probability distribution that the model considers when choosing the next word | **Górna granica skumulowanego rozkładu prawdopodobieństwa, którą model uwzględnia przy wyborze następnego słowa.** | The upper boundary of the cumulative probability distribution that the model considers when choosing the next word | **Górna granica skumulowanego rozkładu prawdopodobieństwa, którą model uwzględnia przy wyborze następnego słowa.** |
| `LLMMDLPARAM` | `4` | 모델이 다음에 올 단어를 선택할 때 고려하는 누적 확률 분포의 상위 경계값. | The upper boundary of the cumulative probability distribution that the model considers when choosing the next word | **Górna granica skumulowanego rozkładu prawdopodobieństwa, którą model uwzględnia przy wyborze następnego słowa.** | The upper boundary of the cumulative probability distribution that the model considers when choosing the next word | **Górna granica skumulowanego rozkładu prawdopodobieństwa, którą model uwzględnia przy wyborze następnego słowa.** |
| `LLMMDLPARAM` | `11` | 1차 retrieval 후보 중 reranker 가 재정렬할 수. | First-stage retrieval candidates fed to reranker. | **Liczba kandydatów z pierwszego etapu retrieval przekazywanych do rerankera.** | First-stage retrieval candidates fed to reranker. | **First-stage retrieval candidates fed to reranker.** _(= en)_ |
| `LLMMODELTP` | `LLMMODELTP01` | Foundation 모델 | Foundation Model | **Model Foundation** | Foundation Model | **Model Foundation** |
| `LLMMODELTP` | `LLMMODELTP02` | Fine-tuned 모델 | Fine-tuned Model | **Model dostrojony** | Fine-tuned Model | **Model dostrojony** |
| `LLMMTRGRP` | `SVC` | 모델 | Model | **Model** | – | – |
| `LLMODELSCH` | `ZZ` | 모델검색조건 | Serch conditions | **Kryteria wyszukiwania modeli** | Serch conditions | **Kryteria wyszukiwania w menu modeli LLMOps** |
| `LLMODELSCH` | `LASTUPDTIME` | 최근 등록순 | Newest | **Najnowsze** | Newest | **Najnowsze** |
| `LLMODELSTAT` | `ZZ` | 모델상태 | Model status | **Status modelu** | Model status | **Status modelu LLMOps** |
| `LLMODELSTAT` | `LLMODELSTAT01` | 학습완료 | Trained | **Wytrenowano** | Trained | **Wytrenowano** |
| `LLMODELSTAT` | `LLMODELSTAT04` | 배포중 | Deploying | **Wdrażanie** | Deploying | **Wdrażanie** |
| `LLMODELSTAT` | `LLMODELSTAT03` | 배포완료 | Deployed | **Wdrożono** | Deployed | **Wdrożono** |
| `LLMODELSTAT` | `LLMODELSTAT02` | 테스트완료 | Tested | **Przetestowano** | Tested | **Przetestowano** |
| `LLMREGSTAT` | `LLMREGSTAT03` | 모델등록중 | Registering | **Rejestrowanie** | Registering | **Rejestrowanie modelu bazowego LLMOps** |
| `LLMSUBMDLTP` | `LLM` | LLM 모델 | LLM Model | **Model LLM** | LLM Model | **Model LLM** |
| `LLMTECH` | `LLMTECH24` | PTQ(무보정) | PTQ (Calibration-Free) | **PTQ (bez kalibracji)** | PTQ (Calibration-Free) | **PTQ (bez kalibracji)** |
| `LLMTECH` | `LLMTECH25` | PTQ(보정) | PTQ (Calibration-Based) | **PTQ (z kalibracją)** | PTQ (Calibration-Based) | **PTQ (z kalibracją)** |
| `LLMTECHGROUP` | `LLMTECHGROUP01` | 사전학습 | Pretraining | **Pretrening** | Pretraining | **Pretrening** |
| `LLMTECHGROUP` | `LLMTECHGROUP02` | 미세조정 | Fine-tuning | **Dostrajanie** | Fine-tuning | **Dostrajanie** |
| `LLMTECHGROUP` | `LLMTECHGROUP03` | 선호도 학습 | Preference Optimization | **Optymalizacja preferencji** | Preference Optimization | **Optymalizacja preferencji** |
| `LLMTECHGROUP` | `LLMTECHGROUP04` | 지식 증류 | Knowledge Distillation | **Destylacja wiedzy** | Knowledge Distillation | **Destylacja wiedzy** |
| `LLMTECHGROUP` | `LLMTECHGROUP06` | 양자화 | Quantization | **Kwantyzacja** | Quantization | **Kwantyzacja** |
| `LLMTECHGROUP` | `LLMTECHGROUP99` | 기타 | Etc | **Inne** | Uncategorized | **Nieskategoryzowane** |
| `LLMTRAIN01` | `ZZ` | LLM Fine Tuning 상태 코드 | Train status | **Status trenowania** | Train status | **Status trenowania** |
| `LLMTRAIN01` | `LLMTRAIN01003` | 학습 완료 | Trained | **Wytrenowano** | Trained | **Wytrenowano** |
| `LLMTRAIN01` | `LLMTRAIN01007` | 모델 확정중 | Confirming | **Potwierdzanie modelu** | Confirming | **Potwierdzanie modelu** |
| `LLMTRAIN01` | `LLMTRAIN01006` | 모델 확정 | Confirmed | **Potwierdzono model** | Confirmed | **Potwierdzono model** |
| `LOADSTAT` | `STABLE` | 여유 | Stable | **Stabilne** | Stable | **Stabilne** |
| `LOADSTAT` | `FATAL` | 부하 | Fatal | **Krytyczne** | Fatal | **Krytyczne** |
| `LOADSTAT` | `READY` | 정지 | Ready | **Gotowe** | Ready | **Gotowe** |
| `LVMHYPPARAM` | `LVMHYPPARAM_01_2` | 학습시 사용하는 프롬프트 | Instance Prompt | **Prompt instancji** | Instance Prompt | **Prompt instancji** |
| `LVMHYPPARAM` | `LVMHYPPARAM_01_4` | 트리거 워드 | Trigger Word | **Słowo wyzwalające** | Trigger Word | **Słowo wyzwalające** |
| `LVMHYPPARAM` | `LVMHYPPARAM_01_8` | 유넷 학습률 | Unet learning Rate | **Learning rate UNet** | Unet learning Rate | **Learning rate UNet** |
| `LVMHYPPARAM` | `LVMHYPPARAM_01_9` | 텍스트 인코더 학습률 | Text Encoder L.R. | **Learning rate enkodera tekstu** | Text Encoder L.R. | **Learning rate enkodera tekstu** |
| `LVMHYPPARAM` | `LVMHYPPARAM_01_10` | 에폭 | Epocks | **Epoki** | Epocks | **Epoki** |
| `LVMMDLPARAM` | `4` | 모델이 다음에 올 단어를 선택할 때 고려하는 누적 확률 분포의 상위 경계값. | The upper boundary of the cumulative probability distribution that the model considers when choosing the next word | **Górna granica skumulowanego rozkładu prawdopodobieństwa, którą model uwzględnia przy wyborze następnego słowa.** | The upper boundary of the cumulative probability distribution that the model considers when choosing the next word | **Górna granica skumulowanego rozkładu prawdopodobieństwa, którą model uwzględnia przy wyborze następnego słowa.** |
| `LVMODELAVL` | `AVAILABLE` | 사용가능 | Avaliable | **Dostępny** | – | – |
| `LVMODELAVL` | `UNUSED` | 미사용 | Unused | **Nieużywany** | – | – |
| `LVMODELAVL` | `NOAUTH` | 권한없음 | No Authorization | **Brak uprawnień** | – | – |
| `LVMODELAVL` | `DIFFCLS` | 클러스터 상이 | Different Cluster | **Inny klaster** | – | – |
| `LVMODELSCH` | `ZZ` | 모델검색조건 | Serch conditions | **Kryteria wyszukiwania modeli** | Serch conditions | **Kryteria wyszukiwania w menu modeli LVMOps** |
| `LVMODELSCH` | `LASTUPDTIME` | 최신순 | Newest | **Najnowsze** | Newest | **Najnowsze** |
| `LVMODELSTAT` | `ZZ` | 모델상태 | Model status | **Status modelu** | Model status | **Status modelu LVMOps** |
| `LVMODELSTAT` | `LVMODELSTAT01` | 학습완료 | Trained | **Wytrenowano** | Trained | **Wytrenowano** |
| `LVMODELSTAT` | `LVMODELSTAT04` | 배포중 | Deploying | **Wdrażanie** | Deploying | **Wdrażanie** |
| `LVMODELSTAT` | `LVMODELSTAT03` | 배포완료 | Deployed | **Wdrożono** | Deployed | **Wdrożono** |
| `LVMODELSTAT` | `LVMODELSTAT02` | 테스트완료 | Tested | **Przetestowano** | Tested | **Przetestowano** |
| `LVMTRAIN01` | `LVMTRAIN01003` | 학습 완료 | Trained | **Wytrenowano** | Trained | **Wytrenowano** |
| `LVMTRAIN01` | `LVMTRAIN01007` | 모델 확정중 | Confirming | **Potwierdzanie modelu** | Confirming | **Potwierdzanie modelu** |
| `LVMTRAIN01` | `LVMTRAIN01006` | 모델 확정 | Confirmed | **Potwierdzono model** | Confirmed | **Potwierdzono model** |
| `MCPSRVCTGR` | `2` | 상품기획 | Product planning | **Planowanie produktu** | Product planning | **Planowanie produktu** |
| `MCPSRVCTGR` | `3` | 마케팅/영업 | Marketing/Sales | **Marketing/Sprzedaż** | Marketing/Sales | **Marketing/Sprzedaż** |
| `MCPSRVCTGR` | `5` | 인사/총무 | Personnel/General Affairs | **HR/Administracja** | Personnel/General Affairs | **HR/Administracja** |
| `MDLDASHTYPE` | `anomaly_detection` | 이상감지 | Anomaly Detection | **Wykrywanie anomalii** | Anomaly Detection | **Wykrywanie anomalii** |
| `MDLSUBTP` | `MDLSUBTP01` | LLM 모델 | LLM Model | **Model LLM** | LLM Model | **Model LLM** |
| `MDLSUBTP` | `MDLSUBTP02` | 기반 Embedding 모델 | Base Embedding Model | **Bazowy model Embedding** | Base Embedding Model | **Bazowy model Embedding** |
| `MDLSUBTP` | `MDLSUBTP03` | Merge 모델 | Merge Model | **Model Merge** | Merge Model | **Model Merge** |
| `MDLSUBTP` | `MDLSUBTP04` | Teacher 모델 | Teacher Model | **Model Teacher** | Teacher Model | **Model Teacher** |
| `MDLSUBTP` | `MDLSUBTP05` | Base 모델 | Base Model | **Model bazowy** | Base Model | **Model bazowy** |
| `MDLSUBTP` | `MDLSUBTP06` | Chat 모델 | Chat Model | **Model Chat** | Chat Model | **Model Chat** |
| `MEMBERAUTH` | `ADMIN` | 관리자 | Administrator | **Administrator** | Administrator | **Administrator** |
| `MEMBERAUTH` | `ANALYST` | 개발자 | Developer | **Deweloper** | Developer | **Deweloper** |
| `MEMBERAUTH` | `VIEWER` | 일반 사용자 | Viewer | **Przeglądający** | Viewer | **Przeglądający** |
| `MEMBERAUTH` | `NONE` | 적용안함 | N/A | **Nie dotyczy** | N/A | **Nie dotyczy** |
| `METERINGZONE` | `PMT` | 프롬프트 | Prompt | **Prompt** | Prompt | **Prompt AI** |
| `METERINGZONE` | `ZZ` | 미터링 발생 ZONE | ZZ | **Strefa pomiaru** | pomiar zone | **Strefa pomiaru** |
| `METERINGZONE` | `INF` | 운영 | Operation | **Produkcja** | Operation | **AI Service – produkcja** |
| `METERING_ENV` | `PMT` | 프롬프트 | Prompt | **Prompt** | Prompt | **Prompt** |
| `METERING_ENV` | `MODEL` | 파인튠드 모델 | Fine-tuned Model | **Model dostrojony** | Fine-tuned Model | **Model dostrojony** |
| `METRIC_KEEP` | `period` | 30일 | 30 days | **30 dni** | 30 days | **30 dni** |
| `MNLTY` | `TTRL` | 튜토리얼 | Tutorial | **Samouczek** | Tutorial | **Samouczek** |
| `MNLTY` | `USFSITE` | 유용한사이트 | Useful sites | **Przydatne strony** | Useful site informacje | **Informacje o przydatnych stronach** |
| `MODELCLASS` | `GENERIC` | 신규학습 | New-Training | **Nowe trenowanie** | Model Class | **Klasa modelu** |
| `MODELCLASS` | `CUSTOM` | 재학습 | Re-Training | **Ponowne trenowanie** | Model Class | **Klasa modelu** |
| `MODELMETA` | `MODELMETA0101` | 다국어 | Multilingual | **Wielojęzyczny** | Multilingual | **Wielojęzyczny** |
| `MODELMETA` | `MODELMETA0201` | 범용 | General | **Ogólne** | General | **Ogólne** |
| `MODELMETA` | `MODELMETA0301` | 범용 | General | **Ogólne** | General | **Ogólne** |
| `MODELMETA` | `MODELMETA0102` | 한국어 | Korean | **Koreański** | Korean | **Koreański** |
| `MODELMETA` | `MODELMETA0202` | 금융 | Finance | **Finanse** | Finance | **Finanse** |
| `MODELMETA` | `MODELMETA0103` | 영어 | English | **Angielski** | English | **Angielski** |
| `MODELMETA` | `MODELMETA0203` | 교육 | Education | **Edukacja** | Education | **Edukacja** |
| `MODELMETA` | `MODELMETA0303` | 요약 | Summarization | **Streszczanie** | Summarization | **Streszczanie** |
| `MODELMETATP` | `MODELMETATP01` | 언어 | Language | **Język** | Language | **Język** |
| `MODELMETATP` | `MODELMETATP02` | 도메인 | Domain | **Domena** | Domain | **Domena** |
| `MODELMETATP` | `MODELMETATP03` | 특화역량 | Specialization | **Specjalizacja** | Specializatione | **Specjalizacja** |
| `MODELMETATP` | `MODELMETATP05` | 용도 | Purpose | **Przeznaczenie** | Purpose | **Przeznaczenie** |
| `MODELOPT01` | `MODELOPT01003` | 모델변환중 | Converting | **Konwertowanie** | Converting | **Konwertowanie** |
| `MODELOPT01` | `MODELOPT01005` | 모델변환완료 | Converted | **Skonwertowano** | Converted | **Skonwertowano** |
| `MODELREG` | `ZZ` | 모델등록 | Model Regist | **Rejestracja modelu** | Model Regist | **Rejestracja modelu** |
| `MODELSTATUS` | `ZZ` | M_모델상태코드 | Model Status | **M_Status modelu** | Model Status | **Status modelu** |
| `MODELTY` | `S` | 시스템 빌트인 학습 모델 | Single model | **Wbudowany model systemowy** | Model typ | **Typ modelu** |
| `NODESTAT` | `NEW` | 신규 | test | **Nowy** | – | – |
| `NOTIFYDTL` | `STT` | 시작 | Start | **Start** | – | – |
| `NOTIFYDTL` | `STP` | 정지 | Stop | **Zatrzymanie** | – | – |
| `NOTIFYDTL` | `APR` | 승인완료 | Approved | **Zatwierdzono** | – | – |
| `NOTIFYDTL` | `RCV` | 복구 | Recovered | **Przywrócono** | – | – |
| `NOTIFYDTL` | `DIS` | 사용불가처리 | Disabled | **Wyłączono** | – | – |
| `NOTIFYMETHOD` | `ZZ` | 알림수단 | Notify Method | **Metoda powiadamiania** | – | – |
| `NOTIFYMETHOD` | `MAIL` | 이메일 | E-mail | **E-mail** | – | – |
| `NOTIFYTYPE` | `SC` | 학습 | Scheduling | **Harmonogramowanie** | – | – |
| `NOTITASK` | `INSTINC` | 인스턴스불일치알림 | Instance Inconsistency Notification | **Powiadomienie o niezgodności instancji** | – | – |
| `PJTDPLYSTTS` | `TERMINATE` | 종료 | End | **Zakończono** | End | **Zakończono** |
| `PKGFILECD` | `ZZ` | 추론패키지파일유형 | PKGFILECD | **Typ pliku pakietu wnioskowania** | Wnioskowanie Package Plik Typ | **Typ pliku pakietu wnioskowania** |
| `PKGFILECD` | `META` | 메타정보 | META | **Metadane** | META Plik | **Plik META JSON pakietu** |
| `PKGFILECD` | `SRC` | 개발소스 | SRC | **Kod źródłowy** | Deweloperskie Model Źródło | **Źródło modelu deweloperskiego** |
| `PKGFILECD` | `REF` | 참조파일 | REF | **Plik referencyjny** | Reference plik | **Plik referencyjny** |
| `PKGFILECD` | `BASE` | 원본바이너리 | BASE | **Oryginalny plik binarny** | Base Binary Plik | **Oryginalny plik binarny** |
| `PKGFILECD` | `CNVRT` | 변환바이너리 | CNVRT | **Skonwertowany plik binarny** | Converted Binary Plik | **Skonwertowany plik binarny** |
| `PKGFILECD` | `IMG` | 이미지 | IMG | **Obraz** | Obraz | **Plik obrazu Docker** |
| `PKGHISTTYPE` | `NW` | 등록 | NW | **Zarejestrowano** | Newly Added | **Nowa rejestracja pakietu wnioskowania** |
| `PKGHISTTYPE` | `MD` | 변경 | MD | **Zmieniono** | Modified | **Zmiana informacji o pakiecie wnioskowania** |
| `PKGHISTTYPE` | `DL` | 다운로드 | DL | **Pobrano** | Pobierz | **Pobranie pliku pakietu** |
| `PKGHISTTYPE` | `EX` | 만료 | EX | **Wygasło** | Wygasłe | **Upłynął okres przechowywania pakietu wnioskowania** |
| `PKGHISTTYPE` | `RM` | 삭제 | RM | **Usunięto** | Removed | **Ręczne usunięcie pakietu wnioskowania** |
| `PKGIMGSTAT` | `SV` | 생성중 | In Progress | **W toku** | Saving Obraz z Docker Registry | **Zapisywanie obrazu z Docker Registry** |
| `PKGSTAT` | `ZZ` | 추론패키지상태 | Package Status | **Status pakietu** | Package Status | **Kod statusu pakietu wnioskowania** |
| `PKGSTAT` | `NEW` | 대기중 | Newly Added | **Nowo dodany** | Newly Added | **Nowo utworzony pakiet** |
| `PKGSTAT` | `IMG` | 생성중 | In Progress | **W toku** | Oczekiwanie for saving Docker Obraz | **Oczekiwanie na zapis obrazu Docker** |
| `PLATTY` | `DLP` | MLDL 플랫폼 | MLDL platform | **Platforma MLDL** | MLDL platform | **Platforma MLDL** |
| `PLATTY` | `TRAIN` | 학습 | Train | **Trenowanie** | – | – |
| `PLATTY` | `MODEL` | 모델 | Model | **Model** | – | – |
| `PODSTATUS` | `ZZ` | 파드 상태 | Pod Status | **Status poda** | – | – |
| `PODSTATUS` | `SUCCEEDED` | 성공 | Succeeded | **Powodzenie** | – | – |
| `PRJMEMROLE` | `Admin` | 관리자 | Administrator | **Administrator** | – | – |
| `PRJMEMROLE` | `Analyst` | 개발자 | Developer | **Deweloper** | – | – |
| `PRJMEMROLE` | `Viewer` | 일반사용자 | Viewer | **Przeglądający** | – | – |
| `PROMPTCTGR` | `1` | 채팅 | Chatting | **Czat** | chatting | **czat** |
| `PROMPTCTGR` | `4` | 추출 | Extraction | **Ekstrakcja** | extraction | **ekstrakcja** |
| `PROMPTCTGR` | `5` | 작문 | Writing | **Pisanie** | writing | **pisanie** |
| `PROMPTCTGR` | `6` | 의견 | Opinion | **Opinia** | opinion | **opinia** |
| `PROMPTCTGR` | `8` | 프롬프트 재작성 | Rewrite Prompt | **Przepisanie promptu** | Rewrite Prompt | **Przepisanie promptu** |
| `PROTOCOL` | `ZZ` | 프로토콜 | Protocol | **Protokół** | Protocol | **Protokół** |
| `PROXYANNOT` | `ZZ` | Proxy기본속성 | Proxy Annotation | **Adnotacja Proxy** | Tłumaczenie | **Lista często używanych ustawień Annotation w Ingress.** |
| `PROXYANNOT` | `proxy-buffering` | Proxy Buffering 활성 여부 | Enble proxy-buffering | **Włącz buforowanie proxy** | Nginx buffering activation status. When włączone, responses odebrano z the backend are stored in pamięć i are not transmitted to the klient until the entire odpowiedź has been buffered. | **Status aktywacji buforowania Nginx. Po włączeniu odpowiedzi otrzymane z backendu są przechowywane w pamięci i nie są przekazywane do klienta, dopóki cała odpowiedź nie zostanie zbuforowana.** |
| `QRTZEXECSTAT` | `START` | 시작 | Start | **Start** | Start | **Start** |
| `QRTZEXECSTAT` | `VETOED` | 중단 | Vetoed | **Przerwano** | Vetoed | **Przerwano** |
| `QRTZJOPGRP` | `NOTIFICATION` | 알림 | Notification | **Powiadomienie** | Notification | **Powiadomienie** |
| `QRTZJOPGRP` | `RISKCENTER` | Risk Center 알림 | Risk Center Alert | **Alert Risk Center** | Risk Center threshold monitoring alert | **Alert monitorowania progów Risk Center** |
| `REFMDLTP` | `REFMDLTP01` | Foundation 모델 | Foundation Model | **Model Foundation** | Foundation Model | **Model Foundation** |
| `REFMDLTP` | `REFMDLTP02` | Fine-tuned 모델 | Fine-tuned Model | **Model dostrojony** | Fine-tuned Model | **Model dostrojony** |
| `REGUSERAUTH` | `Y` | 등록자 확인 | Check RegUser | **Sprawdź rejestrującego** | Check RegUser | **Sprawdź rejestrującego** |
| `REGUSERAUTH` | `N` | 적용안함 | N/A | **Nie dotyczy** | N/A | **Nie dotyczy** |
| `REPLYSTAT` | `N` | 접수 | reception | **Przyjęto** | reception | **Przyjęto** |
| `REPLYSTAT` | `ZZ` | 답변진행상태 | reply progress status | **Status odpowiedzi** | progress status | **Status postępu** |
| `REPLYSTAT` | `I` | 처리중 | receipting | **Przetwarzanie** | receipting | **Przetwarzanie** |
| `RESIZE` | `ZZ` | 이미지 리사이즈 | RESIZE | **Zmiana rozmiaru obrazu** | RESIZE | **Zmiana rozmiaru obrazu** |
| `REVSCHCYCLE` | `01` | 한번 | Once | **Raz** | – | – |
| `REVSCHCYCLE` | `02` | 매일 | Everyday | **Codziennie** | – | – |
| `REVSCHCYCLE` | `03` | 매주 | Everyweek | **Co tydzień** | – | – |
| `REVSCHCYCLE` | `4` | 매월 | every month | **Co miesiąc** | – | – |
| `REVTYPE` | `START` | 시작 | Start | **Start** | – | – |
| `REVTYPE` | `STOP` | 정지 | Stop | **Zatrzymanie** | – | – |
| `ROUTE_ST` | `ZZ` | 라우팅 전략 유형 | Routing Strategy | **Strategia routingu** | Routing Strategy | **Strategia routingu** |
| `ROUTE_ST` | `01` | 프롬프트 기반 라우팅 | Prompt based | **Na podstawie promptu** | Prompt based | **Routing na podstawie promptu** |
| `ROUTE_ST` | `02` | 로드밸런싱 기반 라우팅 | Load balancing based | **Na podstawie równoważenia obciążenia** | Load balancing based | **Routing na podstawie równoważenia obciążenia** |
| `ROUTE_STGY_TYPE` | `ZZ` | Routing 방식 | Routing Strategy | **Strategia routingu** | Routing Strategy | **Strategia routingu** |
| `ROUTE_ST_TP` | `0101` | 기본 | Default | **Domyślny** | OpenAI Embedding based | **Na podstawie cech modelu** |
| `ROUTE_ST_TP` | `0201` | 무작위 분산 | Random Distribution | **Rozdział losowy** | Random load balancing | **Losowe równoważenie obciążenia** |
| `ROUTE_ST_TP` | `0202` | 부하 기반 분산 | Load-Based Distribution | **Rozdział na podstawie obciążenia** | Load-based load balancing | **Równoważenie na podstawie obciążenia** |
| `ROUTE_ST_TP` | `0203` | 지연 기반 분산 | Latency-Based Distribution | **Rozdział na podstawie opóźnienia** | Latency-based load balancing | **Równoważenie na podstawie opóźnienia** |
| `RSVCYCLE` | `REPEAT` | 반복 | Repeat | **Powtarzanie** | Repeated in period | **Powtarzane okresowo** |
| `RSVCYCLE` | `ONCE` | 1회 | Once | **Raz** | Wykonano only once | **Wykonywane tylko raz** |
| `RSVHISTTYPE` | `INSERT` | 최초등록 | Inserted | **Zarejestrowano** | – | – |
| `RSVHISTTYPE` | `RESCHEDULE` | 주기변경 | Rescheduled | **Zmieniono harmonogram** | Harmonogram zmieniono | **Zmieniono harmonogram** |
| `RSVSTATUS` | `PASSED` | 미실행 | Passed | **Pominięto** | – | – |
| `RSVSTATUS` | `DISABLED` | 비활성화 | Disabled | **Wyłączono** | – | – |
| `RSVTARGET` | `CLST` | 클러스터 | Cluster | **Klaster** | – | – |
| `RUNLOCTYPE` | `MO` | 모델 | Model | **Model** | Model | **Model** |
| `RUNRSTTYPE` | `PASS` | 미실행 | Pass | **Pominięto** | – | – |
| `RUNRSTTYPE` | `START` | 시작 | Start | **Start** | – | – |
| `RUNSTSTYPE` | `NEW` | 신규 | NEW | **NOWY** | – | – |
| `RUNSTSTYPE` | `CREATE` | 생성 | CREATE | **UTWORZENIE** | – | – |
| `RUNSTSTYPE` | `START` | 시작 | START | **START** | – | – |
| `RUNSTSTYPE` | `STOP` | 정지 | STOP | **ZATRZYMANIE** | – | – |
| `RUNSTSTYPE` | `DELETE` | 삭제 | DELETE | **USUNIĘCIE** | – | – |
| `RUNSTSTYPE` | `RETRIEVE` | 조회 | RETRIEVE | **ODCZYT** | – | – |
| `RUNSTSTYPE` | `UPDATE` | 수정 | UPDATE | **AKTUALIZACJA** | – | – |
| `RUNSTSTYPE` | `STOP REFRESH` | 복구 | RESET | **PRZYWRÓCENIE** | – | – |
| `RUNSTSTYPE` | `IMGSAV` | 이미지저장 | SAVE IMAGE | **ZAPIS OBRAZU** | – | – |
| `RUNSTSTYPE` | `RESET` | 복구 | RESET | **PRZYWRÓCENIE** | – | – |
| `RUNSTSTYPE` | `FORCE_STOP` | 강제정지 | FORCE STOP | **WYMUSZONE ZATRZYMANIE** | – | – |
| `RUNSTSTYPE` | `IMGSAVSTART` | 이미지저장시작 | SAVE IMAGE START | **START ZAPISU OBRAZU** | – | – |
| `RUNSTSTYPE` | `IMGSAVEND` | 이미지저장종료 | SAVE IMAGE END | **KONIEC ZAPISU OBRAZU** | – | – |
| `RUNSTSTYPE` | `UPGRADE` | 업그레이드 | UPGRADE | **UAKTUALNIENIE** | – | – |
| `RUNSTSTYPE` | `ROLLBACK` | 롤백 | ROLLBACK | **WYCOFANIE** | – | – |
| `RUNSTSTYPE` | `CUSTOMIMGSAVESTART` | 커스텀이미지저장시작 | SAVE CUSTOM IMAGE START | **START ZAPISU OBRAZU NIESTANDARDOWEGO** | – | – |
| `RUNSTSTYPE` | `CUSTOMIMGSAVEEND` | 커스텀이미지저장종료 | SAVE CUSTOM IMAGE END | **KONIEC ZAPISU OBRAZU NIESTANDARDOWEGO** | – | – |
| `RUNTYPE` | `EXPR` | 만료 | Expire | **Wygaśnięcie** | – | – |
| `R_MCP_TOOL` | `prompt` | 프롬프트 | Prompt | **Prompt** | Prompt | **Prompt** |
| `SCHHISTRSLT` | `START` | 시작 | Start | **Start** | – | – |
| `SCHHISTRSLT` | `POSTPONE` | 보류 | Postpone | **Odroczono** | – | – |
| `SCHHISTTYPE` | `TRAIN` | 학습 | Train | **Trenowanie** | – | – |
| `SCHHISTTYPE` | `STOP` | 실행중지 | Stop | **Zatrzymanie** | – | – |
| `SECRETTYPSUB` | `tls.crt` | 인증서 | Certificate | **Certyfikat** | – | – |
| `SECRETTYPSUB` | `tls.key` | 키 | Key | **Klucz** | – | – |
| `SMJOBSTATUS` | `IN_PROGRESS` | 진행 중 | In Progress | **W toku** | – | – |
| `SMJOBSTATUS` | `STOPPING` | 정지 중 | Stopping | **Zatrzymywanie** | – | – |
| `SPAN_CTGR` | `INFRA_IO` | 인프라 | INFRA | **INFRA** | INFRA | **INFRA** |
| `SPAN_CTGR` | `OTHER` | 미분류 | OTHERS | **INNE** | OTHERS | **INNE** |
| `SUBCATEGORY` | `ZZ` | 업무세부영역 | SubCategory | **Podkategoria** | – | – |
| `SUBCATEGORY` | `ADMIN` | 기본 | Info | **Informacje** | – | – |
| `SUBCATEGORY` | `CLUSTER` | 기본 | Info | **Informacje** | – | – |
| `SUBCATEGORY` | `DATASET` | 기본 | Info | **Informacje** | – | – |
| `SUBCATEGORY` | `PROJECT` | 기본 | Info | **Informacje** | – | – |
| `SUBCATEGORY` | `UNITMODEL` | 기본 | Info | **Informacje** | – | – |
| `SUBCATEGORY` | `KL_OPERATION` | 파이프라인 오퍼레이션 | Pipeline Operation | **Operacja potoku** | Pipeline Operation | **Operacja potoku** |
| `SUBCATEGORY` | `SYNTHESIS` | 합성 Dataset 생성 | SYNTHESIS | **Synteza zbioru danych** | – | – |
| `SUBCATEGORY` | `EXTRACT` | Dataset 추출 | EXTRACT | **Wyodrębnianie zbioru danych** | – | – |
| `SUBCATEGORY` | `WORKFLOW` | 학습 | Workflow | **Workflow** | – | – |
| `SUBCATEGORY` | `KL_VARIATION` | 베리에이션 | Variation | **Wariacja** | Variation | **Variation** _(= en)_ |
| `SUBCATEGORY` | `RF_SCHEDULE` | 학습스케쥴 | RF_SCHEDULE | **Harmonogram trenowania** | – | – |
| `SUBCATEGORY` | `ROUTER_SERVING` | 라우터 서빙 | Router Serving | **Serving routera** | Router Serving | **Serving routera** |
| `SVCGRP` | `ZZ` | M_서비스그룹 | M_ServiceGroup | **M_Grupa usług** | Usługa Grupa | **Grupa usług** |
| `TRACE_DUR` | `5m` | 5분 전 | 5 minutes ago | **5 minut temu** | 5 minutes ago | **5 minut temu** |
| `TRACE_DUR` | `30m` | 30분 전 | 30 minutes ago | **30 minut temu** | 30 minutes ago | **30 minut temu** |
| `TRACE_DUR` | `1h` | 1시간 전 | 1 hour ago | **1 godzinę temu** | 1 hour ago | **1 godzinę temu** |
| `TRACE_DUR` | `6h` | 6시간 전 | 6 hours ago | **6 godzin temu** | 6 hours ago | **6 godzin temu** |
| `TRACE_DUR` | `24h` | 24시간 전 | 24 hours ago | **24 godziny temu** | 24 hours ago | **24 godziny temu** |
| `TRACE_DUR` | `2d` | 2일 전 | 2 days ago | **2 dni temu** | 2 days ago | **2 dni temu** |
| `TRACE_DUR` | `3d` | 3일 전 | 3 days ago | **3 dni temu** | 3 days ago | **3 dni temu** |
| `TRACE_DUR` | `5d` | 5일 전 | 5 days ago | **5 dni temu** | 5 days ago | **5 dni temu** |
| `TRACE_DUR` | `7d` | 7일 전 | 7 days ago | **7 dni temu** | 7 days ago | **7 dni temu** |
| `TRACE_KEEP` | `period` | 30일 | 30 days | **30 dni** | 30 days | **30 dni** |
| `TRACE_STATUS` | `unset` | 성공 | SUCCESS | **SUKCES** | SUCCESS | **SUKCES** |
| `TRACE_STATUS` | `error` | 실패 | ERROR | **BŁĄD** | ERROR | **BŁĄD** |
| `TRAIN01` | `TRAIN01006` | 학습사전작업 | Preprocessing | **Przetwarzanie wstępne** | Learning Status | **Status trenowania** |
| `TRAIN01` | `TRAIN01003` | 학습완료 | Trained | **Wytrenowano** | Learning Status | **Status trenowania** |
| `TRAIN01` | `TRAIN01007` | 학습완료(스냅샷 미생성) | No snapshot | **Brak snapshotu** | Learning Status | **Status trenowania** |
| `TRAIN02` | `TRAIN02001` | 학습 | Learning | **Trenowanie** | Learning Graph Typ | **Typ wykresu trenowania** |
| `TRAIN02` | `TRAIN02002` | 검증 | Verification | **Walidacja** | Learning Graph Typ | **Typ wykresu trenowania** |
| `TRAINARTSTAT` | `TRAINARTSTAT01` | 생성중 | Creating | **Tworzenie** | Creating | **Tworzenie** |
| `TRNHISTCOL` | `TRNHISTCOL05` | Foundation 모델 | Foundation Model | **Model Foundation** | Foundation Model | **Model Foundation** |
| `TRNHISTCOL` | `TRNHISTCOL06` | Base 모델 | Base Model | **Model bazowy** | Base Model | **Model bazowy** |
| `TRNHISTCOL` | `TRNHISTCOL07` | Base Embedding 모델 | Base Embedding Model | **Bazowy model Embedding** | Base Embedding Model | **Bazowy model Embedding** |
| `TRNHISTCOL` | `TRNHISTCOL11` | Tuning 방법 | Tuning Method | **Metoda dostrajania** | Tuning Method | **Metoda dostrajania** |
| `TRNMODELTP` | `TRNMODELTP01` | Foundation 모델 | Foundation Model | **Model Foundation** | Foundation Model | **Model Foundation** |
| `TRNMODELTP` | `TRNMODELTP02` | Fine-tuned 모델 | Fine-tuned Model | **Model dostrojony** | Fine-tuned Model | **Model dostrojony** |
| `TRNRSLTSTAT` | `1` | 대기중 | Ready | **Oczekiwanie** | – | – |
| `URGCLASS` | `ZZ` | M_이슈긴급성 | Urgency | **M_Pilność problemu** | – | – |
| `URGCLASS` | `01` | 상 | High | **Wysoka** | – | – |
| `URGCLASS` | `02` | 중 | Middle | **Średnia** | – | – |
| `URGCLASS` | `03` | 하 | Low | **Niska** | – | – |
| `USERACCESSTY` | `ZZ` | 사용자접근유형 | USERACCESSTY | **Typ dostępu użytkownika** | USERACCESSTY | **Typ dostępu użytkownika** |
| `USERACCESSTY` | `U` | 수정 | Modify | **Modyfikacja** | Modify | **Modyfikacja** |
| `USERAUTH` | `SAU` | SAU만 가능 | SAU Only | **Tylko SAU** | SAU Only | **Tylko SAU** |
| `USERAUTH` | `CAU` | CAU 이상만 가능 | SAU/CAU Only | **Tylko SAU/CAU** | SAU/CAU Only | **Tylko SAU/CAU** |
| `USERAUTH` | `NONE` | 적용안함 | N/A | **Nie dotyczy** | N/A | **Nie dotyczy** |
| `USERCONNTY` | `I` | 로그인 | login in | **Logowanie** | login in | **Logowanie** |
| `USERCONNTY` | `O` | 로그아웃 | login out | **Wylogowanie** | login out | **Wylogowanie** |
| `USEYN` | `N` | 미사용 | Unused | **Nieużywane** | Unused | **Nieużywane** |
| `VERIFYSTAT` | `ZZ` | 검증상태 | Verification Status | **Status weryfikacji** | Verification Status | **Status weryfikacji** |
| `VERIFYSTAT` | `VERIFYSTAT01` | 검증진행중 | Verifying | **Weryfikowanie** | Verifying | **Weryfikowanie** |
| `VERIFYSTAT` | `VERIFYSTAT02` | 검증완료 | Verified | **Zweryfikowano** | Verified | **Zweryfikowano** |
| `VERIFYTYPE` | `VERIFYTYPE02` | 모델 해시 검증 | Model Hash Verification | **Weryfikacja hasha modelu** | Model Hash Verification | **Weryfikacja hasha modelu** |
| `VERIFYTYPE` | `VERIFYTYPE03` | 모델 확장자 검증 | Model Extension Verification | **Weryfikacja rozszerzenia modelu** | Model Extension Verification | **Weryfikacja rozszerzenia modelu** |
| `VMCP_STATUS` | `TST` | 테스트 | Test | **Test** | Test | **Test** |
| `VMODELSTAT` | `ZZ` | 비전모델상태코드 | Vision Model Status | **Status modelu wizyjnego** | Vision Model Status | **Status modelu wizyjnego** |
| `VMODELSTAT` | `VMODELSTAT01` | 모델확정 | Confirmed | **Potwierdzono** | Confirmed | **Potwierdzono** |
| `VMODELSTAT` | `VMODELSTAT03` | 배포완료 | Deployed | **Wdrożono** | Deployed | **Wdrożono** |
| `WEEK` | `0` | 월요일 | Monday | **Poniedziałek** | Monday | **Poniedziałek** |
| `WEEK` | `1` | 화요일 | Tuesday | **Wtorek** | Tuesday | **Wtorek** |
| `WEEK` | `2` | 수요일 | Wednesday | **Środa** | Wednesday | **Środa** |
| `WEEK` | `3` | 목요일 | Thursday | **Czwartek** | Thursday | **Czwartek** |
| `WEEK` | `4` | 금요일 | Friday | **Piątek** | Friday | **Piątek** |
| `WEEK` | `5` | 토요일 | Saturday | **Sobota** | Saturday | **Sobota** |
| `WEEK` | `6` | 일요일 | Sunday | **Niedziela** | Sunday | **Niedziela** |
| `WEEKCODE` | `0` | 월 | Mon | **pon.** | – | – |
| `WEEKCODE` | `1` | 화 | Tue | **wt.** | – | – |
| `WEEKCODE` | `2` | 수 | Wed | **śr.** | – | – |
| `WEEKCODE` | `3` | 목 | Thu | **czw.** | – | – |
| `WEEKCODE` | `4` | 금 | Fri | **pt.** | – | – |
| `WEEKCODE` | `5` | 토 | Sat | **sob.** | – | – |
| `WEEKCODE` | `6` | 일 | Sun | **niedz.** | – | – |

## Lệnh UPDATE (554 dòng)

```sql
SET NAMES utf8mb4;

UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Start', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ACTION' AND CODE_ID = 'START' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zatrzymaj', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ACTION' AND CODE_ID = 'STOP' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Ponów', CODE_DESC = 'Ponów', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ANLYENVSTAT' AND CODE_ID = 'RENEW' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Przygotowywanie', CODE_DESC = 'Przygotowywanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ANLYENVSTAT' AND CODE_ID = 'PREPARE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Przetwarzanie', CODE_DESC = 'Przetwarzanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ANLYENVSTAT' AND CODE_ID = 'MAKE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Gotowe', CODE_DESC = 'Gotowe', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ANLYENVSTAT' AND CODE_ID = 'READY' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Nieznany', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ANLYENVSTAT' AND CODE_ID = 'UNKNOWN' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'M_Proces analizy', CODE_DESC = 'Proces analizy', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ANLYPROC' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Planowanie', CODE_DESC = 'Planowanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ANLYPROC' AND CODE_ID = '01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Modelowanie AI', CODE_DESC = 'Modelowanie AI', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ANLYPROC' AND CODE_ID = '02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Projektowanie', CODE_DESC = 'Projektowanie systemu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ANLYPROC' AND CODE_ID = '03' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Test', CODE_DESC = 'Test', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ANLYPROC' AND CODE_ID = '05' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Planowanie', CODE_DESC = 'Planowanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ANLYPROC' AND CODE_ID = '21' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'EDA', CODE_DESC = 'Eksploracyjna analiza danych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ANLYPROC' AND CODE_ID = '23' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Modelowanie', CODE_DESC = 'Modelowanie i walidacja', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ANLYPROC' AND CODE_ID = '24' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Podsumowanie', CODE_DESC = 'Podsumowanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ANLYPROC' AND CODE_ID = '25' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Aktywacja', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'APRVHISTTYPE' AND CODE_ID = 'AC' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zmieniono', CODE_DESC = 'Zmieniono', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'APRVHISTTYPE' AND CODE_ID = 'MD' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Dezaktywacja', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'APRVHISTTYPE' AND CODE_ID = 'DA' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Usunięto', CODE_DESC = 'Usunięto', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'APRVHISTTYPE' AND CODE_ID = 'RM' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zatwierdzono', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'APRVREQSTAT' AND CODE_ID = 'AR' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Usunięto', CODE_DESC = 'Usunięto', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'APRVRHISTYPE' AND CODE_ID = 'RM' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Przeniesienie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'APRVTARGET' AND CODE_ID = 'TF' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zmiana', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'APRVTASK' AND CODE_ID = '01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Nieużywane', CODE_DESC = 'Nieużywane', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'APRVUSEYN' AND CODE_ID = 'N' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Staging', CODE_DESC = 'Staging', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ATFTDPLYTP' AND CODE_ID = 'S' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zewn. MCP', CODE_DESC = 'Zewn. MCP', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ATFT_TYPE' AND CODE_ID = 'EXMCP' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wyślij e-mail', CODE_DESC = 'Wyślij e-mail', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'BATCHTY' AND CODE_ID = 'EMAIL' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ biznesowy', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'BUSINESSTY' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wspólne', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CATEGORY' AND CODE_ID = 'COMMON' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Klaster', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CATEGORY' AND CODE_ID = 'CLUSTER' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Model jednostkowy', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CATEGORY' AND CODE_ID = 'UNITMODEL' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'LG Electronics', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COMP' AND CODE_ID = 'LGE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'LG Chem', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COMP' AND CODE_ID = 'LGC' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'LG Hausys', CODE_DESC = 'LG Hausys', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COMP' AND CODE_ID = 'LHA' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'LG Science Park', CODE_DESC = 'LG Science Park', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'COMP' AND CODE_ID = 'LSP' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wymagane MFA', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONFIGKEY' AND CODE_ID = 'auth.mfa.required.yn' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'URL niestandardowej strony logowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'CONFIGKEY' AND CODE_ID = 'loginpage.custom.url' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Tekst', CODE_DESC = 'Tekst', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DATACLSF' AND CODE_ID = '02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Głos', CODE_DESC = 'Głos', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DATACLSF' AND CODE_ID = '03' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wideo', CODE_DESC = 'Wideo', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DATACLSF' AND CODE_ID = '04' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Sygnał', CODE_DESC = 'Sygnał', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DATACLSF' AND CODE_ID = '05' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Tabela', CODE_DESC = 'Tabela', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DATACLSF' AND CODE_ID = '06' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Inne', CODE_DESC = 'Inne', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DATACLSF' AND CODE_ID = '99' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Dostrajanie – LLM', CODE_DESC = 'Tekst (LLM)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DATACLSF' AND CODE_ID = '97' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Dostrajanie – Embedding&Reranker', CODE_DESC = 'Tekst (Embedding&Reranker)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DATACLSF' AND CODE_ID = '93' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Trenowanie', CODE_DESC = 'Trenowanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DATAMETA' AND CODE_ID = 'DATAMETA0101' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Ogólne', CODE_DESC = 'Ogólne', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DATAMETA' AND CODE_ID = 'DATAMETA0201' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Finanse', CODE_DESC = 'Finanse', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DATAMETA' AND CODE_ID = 'DATAMETA0202' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Edukacja', CODE_DESC = 'Edukacja', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DATAMETA' AND CODE_ID = 'DATAMETA0203' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Przeznaczenie', CODE_DESC = 'Przeznaczenie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DATAMETATP' AND CODE_ID = 'DATAMETATP01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Domena', CODE_DESC = 'Domena', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DATAMETATP' AND CODE_ID = 'DATAMETATP02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'M_Metoda rejestracji danych', CODE_DESC = 'Metoda rejestracji danych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DATAREG' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'M_Status zbioru danych', CODE_DESC = 'Status zbioru danych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DATASTATUS' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Na podstawie dokumentów', CODE_DESC = 'Na podstawie dokumentów', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DATASYNTHTP' AND CODE_ID = 'DATASYNTHTP01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Na podstawie danych', CODE_DESC = 'Na podstawie danych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DATASYNTHTP' AND CODE_ID = 'DATASYNTHTP02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Syntetyzowanie', CODE_DESC = 'Syntetyzowanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DATASYTHSTAT' AND CODE_ID = 'DATASYTHSTAT02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zsyntetyzowano', CODE_DESC = 'Zsyntetyzowano', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DATASYTHSTAT' AND CODE_ID = 'DATASYTHSTAT04' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wygenerowano kontekst', CODE_DESC = 'Wygenerowano kontekst', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DATASYTHSTEP' AND CODE_ID = 'DATASYTHSTEP02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Przefiltrowano kontekst', CODE_DESC = 'Przefiltrowano kontekst', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DATASYTHSTEP' AND CODE_ID = 'DATASYTHSTEP03' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Oceniono jakość', CODE_DESC = 'Oceniono jakość', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DATASYTHSTEP' AND CODE_ID = 'DATASYTHSTEP07' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'M_Typ danych', CODE_DESC = 'Typ danych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DATATP' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Strukturalne', CODE_DESC = 'Strukturalne', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DATATP' AND CODE_ID = '01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Niestrukturalne', CODE_DESC = 'Niestrukturalne', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DATATP' AND CODE_ID = '02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Inne', CODE_DESC = 'Inne', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DATATP' AND CODE_ID = '99' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Dzień tygodnia (skrót)', CODE_DESC = 'Dzień tygodnia – wersja skrócona', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DAYOFWEEK' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'niedz.', CODE_DESC = 'Niedziela', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DAYOFWEEK' AND CODE_ID = '0' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'pon.', CODE_DESC = 'Poniedziałek', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DAYOFWEEK' AND CODE_ID = '1' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'wt.', CODE_DESC = 'Wtorek', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DAYOFWEEK' AND CODE_ID = '2' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'śr.', CODE_DESC = 'Środa', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DAYOFWEEK' AND CODE_ID = '3' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'czw.', CODE_DESC = 'Czwartek', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DAYOFWEEK' AND CODE_ID = '4' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'pt.', CODE_DESC = 'Piątek', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DAYOFWEEK' AND CODE_ID = '5' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'sob.', CODE_DESC = 'Sobota', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DAYOFWEEK' AND CODE_ID = '6' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Model standardowy', CODE_DESC = 'Tensorflow', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DEPLOY_MODEL' AND CODE_ID = 'TENSOR' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Model skonwertowany', CODE_DESC = 'TensorRT', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DEPLOY_MODEL' AND CODE_ID = 'TENSORRT' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Serving', CODE_DESC = 'Serving', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DEVENVTP' AND CODE_ID = 'SERVING' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Ponów', CODE_DESC = 'Ponów', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DLPDPLYSTTS' AND CODE_ID = 'RENEW' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Przygotowywanie', CODE_DESC = 'Przygotowywanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DLPDPLYSTTS' AND CODE_ID = 'PREPARE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Przetwarzanie', CODE_DESC = 'Przetwarzanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DLPDPLYSTTS' AND CODE_ID = 'MAKE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Gotowe', CODE_DESC = 'Gotowe', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DLPDPLYSTTS' AND CODE_ID = 'READY' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Brak odpowiedzi', CODE_DESC = 'Brak odpowiedzi', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DLPDPLYSTTS' AND CODE_ID = 'UNKNOWN' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Horovod – ocena', CODE_DESC = 'Horovod – ocena', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DLPJOB' AND CODE_ID = 'HVD_EVA' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Horovod – zdefiniowane przez użytkownika', CODE_DESC = 'Horovod – zdefiniowane przez użytkownika', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DLPJOB' AND CODE_ID = 'HVD_USER' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Przetwarzanie wstępne', CODE_DESC = 'Przetwarzanie wstępne', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DLPJOB' AND CODE_ID = 'PRE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Horovod', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DLPJOB' AND CODE_ID = 'HVD' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Konwersja modelu', CODE_DESC = 'Konwersja modelu (optymalizacja)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DLPJOB' AND CODE_ID = 'CVT' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Tworzenie', CODE_DESC = 'Tworzenie zasobów do trenowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DLPJOBSTAS' AND CODE_ID = '04' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Automatyczne zatrzymanie', CODE_DESC = 'Zatrzymano automatycznie z powodu przekroczenia limitu czasu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DLPJOBSTAS' AND CODE_ID = '05' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Ogólne', CODE_DESC = 'Ogólne', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DLPNODETP' AND CODE_ID = 'ALL' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Infrastruktura', CODE_DESC = 'Infrastruktura', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DLPNODETP' AND CODE_ID = 'INFRA' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Domyślny', CODE_DESC = 'Domyślny', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DLPPOOLTP' AND CODE_ID = 'default' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Tworzenie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DLPPRJSTTS' AND CODE_ID = 'CREING' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Aktualizowanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DLPPRJSTTS' AND CODE_ID = 'UPDING' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Usuwanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DLPPRJSTTS' AND CODE_ID = 'DELING' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Oczekuje na zatwierdzenie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'DLPPRJSTTS' AND CODE_ID = 'APRV' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Nie wygenerowano logu Caffe', CODE_DESC = 'Błąd podczas trenowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ERRTRAIN' AND CODE_ID = 'ERRTRAIN001' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Za mało miejsca na dysku', CODE_DESC = 'Błąd podczas trenowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ERRTRAIN' AND CODE_ID = 'ERRTRAIN006' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Ocenianie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVAL01' AND CODE_ID = 'EVAL01003' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Oceniono', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVAL01' AND CODE_ID = 'EVAL01004' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Potwierdzono model', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVAL01' AND CODE_ID = 'EVAL01008' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Brak logu zakończenia', CODE_DESC = 'Brak logu zakończenia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVAL02' AND CODE_ID = '02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Błąd zapisu modelu', CODE_DESC = 'Błąd zapisu modelu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVAL02' AND CODE_ID = '04' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Błąd agregacji wyników', CODE_DESC = 'Błąd agregacji wyników', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVAL02' AND CODE_ID = '07' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Model', CODE_DESC = 'Model', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVALLBCOL' AND CODE_ID = 'EVALLBCOL01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Model Foundation', CODE_DESC = 'Model Foundation', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVALLBCOL' AND CODE_ID = 'EVALLBCOL03' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Średnia benchmarków', CODE_DESC = 'Średnia benchmarków', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVALLBCOL' AND CODE_ID = 'EVALLBCOL06' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Seria E5', CODE_DESC = 'Seria E5', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVALPRESET' AND CODE_ID = 'EVALPRESET01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Odczyt', CODE_DESC = 'Odczyt listy/szczegółów', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_ACTION' AND CODE_ID = 'RETRIEVE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Start', CODE_DESC = 'Start', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_ACTION' AND CODE_ID = 'START' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zatrzymanie', CODE_DESC = 'Zatrzymanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_ACTION' AND CODE_ID = 'STOP' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Konwersja', CODE_DESC = 'Konwersja', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_ACTION' AND CODE_ID = 'CONVERT' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wygaśnięcie', CODE_DESC = 'Wygaśnięcie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_ACTION' AND CODE_ID = 'EXPIRE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wykrycie', CODE_DESC = 'Wykrycie dryfu danych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_ACTION' AND CODE_ID = 'DETECT' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Trenowanie', CODE_DESC = 'Trenowanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_ACTION' AND CODE_ID = 'TRAIN' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Autoskalowanie', CODE_DESC = 'Autoskalowanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_ACTION' AND CODE_ID = 'AUTOSCALE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Przekroczono próg opóźnienia odpowiedzi', CODE_DESC = 'Przekroczono próg opóźnienia odpowiedzi', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_ACTION' AND CODE_ID = 'LATENCY_BREACH' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Opóźnienie odpowiedzi wróciło do normy', CODE_DESC = 'Opóźnienie odpowiedzi wróciło do normy', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_ACTION' AND CODE_ID = 'LATENCY_RECOVERED' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Przekroczono próg wskaźnika błędów', CODE_DESC = 'Przekroczono próg wskaźnika błędów', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_ACTION' AND CODE_ID = 'ERROR_BREACH' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wskaźnik błędów wrócił do normy', CODE_DESC = 'Wskaźnik błędów wrócił do normy', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_ACTION' AND CODE_ID = 'ERROR_RECOVERED' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wykryto gwałtowny wzrost tokenów', CODE_DESC = 'Wykryto gwałtowny wzrost tokenów', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_ACTION' AND CODE_ID = 'TOKEN_BREACH' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wzrost tokenów ustąpił', CODE_DESC = 'Wzrost tokenów ustąpił', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_ACTION' AND CODE_ID = 'TOKEN_RECOVERED' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Przekroczono próg użycia GPU', CODE_DESC = 'Przekroczono próg użycia GPU', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_ACTION' AND CODE_ID = 'GPU_BREACH' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Użycie GPU wróciło do normy', CODE_DESC = 'Użycie GPU wróciło do normy', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_ACTION' AND CODE_ID = 'GPU_RECOVERED' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Przekroczono próg użycia CPU', CODE_DESC = 'Przekroczono próg użycia CPU', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_ACTION' AND CODE_ID = 'CPU_BREACH' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Użycie CPU wróciło do normy', CODE_DESC = 'Użycie CPU wróciło do normy', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_ACTION' AND CODE_ID = 'CPU_RECOVERED' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Przekroczono próg użycia pamięci', CODE_DESC = 'Przekroczono próg użycia pamięci', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_ACTION' AND CODE_ID = 'MEMORY_BREACH' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Użycie pamięci wróciło do normy', CODE_DESC = 'Użycie pamięci wróciło do normy', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_ACTION' AND CODE_ID = 'MEMORY_RECOVERED' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Debugowanie', CODE_DESC = 'Debugowanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_LEVEL' AND CODE_ID = 'DEBUG' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Dostrajanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_SOURCE' AND CODE_ID = 'MODELTRAIN' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Model jednostkowy', CODE_DESC = 'Model jednostkowy', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_SOURCE' AND CODE_ID = 'UNITMODEL' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Testowanie', CODE_DESC = 'Testowanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_SOURCE' AND CODE_ID = 'TESTING' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Bezpieczeństwo', CODE_DESC = 'Bezpieczeństwo', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_SOURCE' AND CODE_ID = 'SECURITY' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Model Custom Lab', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_SOURCE' AND CODE_ID = 'TRAINDEVATFT' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Powiadomienie', CODE_DESC = 'Powiadomienie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_SOURCE' AND CODE_ID = 'NOTIFICATION' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Modelowanie wielokrotnego użytku', CODE_DESC = 'Modelowanie wielokrotnego użytku', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_SOURCE' AND CODE_ID = 'REUSABLE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wizja', CODE_DESC = 'Wizja', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_SOURCE' AND CODE_ID = 'VISION' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Dryf danych', CODE_DESC = 'Dryf danych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_SOURCE' AND CODE_ID = 'DRIFT' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Serving – Stage', CODE_DESC = 'Serving – Stage', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_SOURCE' AND CODE_ID = 'STAGESERVING' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Status Serving', CODE_DESC = 'Status Serving', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_SOURCE' AND CODE_ID = 'SERVINGSTATUS' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Alert', CODE_DESC = 'Alert', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVENT_TYPE' AND CODE_ID = 'ALERT' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Przyjęto', CODE_DESC = 'Przyjęto', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EVTPROSTTS' AND CODE_ID = '02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Podgląd szczegółów', CODE_DESC = 'Podgląd szczegółów', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'EXPRSVCTP' AND CODE_ID = 'VIEW' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Logowanie', CODE_DESC = 'Logowanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'FAQTY' AND CODE_ID = 'LOGIN' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Inne', CODE_DESC = 'Inne', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'FAQTY' AND CODE_ID = 'ETC' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Tworzenie', CODE_DESC = 'Generowanie hasha', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'FILEHASHSTAT' AND CODE_ID = 'FILEHASHSTAT01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Dane osobowe', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'FTCTGR' AND CODE_ID = 'PRIVACY' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Informacje poufne', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'FTCTGR' AND CODE_ID = 'SECURITY' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wyrażenie regularne', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'FTMTYPE' AND CODE_ID = 'REGEXP' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Planowanie produktu', CODE_DESC = 'Planowanie produktu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'GEN_FLW_TYPE' AND CODE_ID = '2' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Marketing/Sprzedaż', CODE_DESC = 'Marketing/Sprzedaż', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'GEN_FLW_TYPE' AND CODE_ID = '3' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'HR/Administracja', CODE_DESC = 'HR/Administracja', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'GEN_FLW_TYPE' AND CODE_ID = '5' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Do trenowania', CODE_DESC = 'Typ obrazu przy ponownym trenowaniu – do trenowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'IMG01' AND CODE_ID = 'IMG01001' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Do walidacji', CODE_DESC = 'Typ obrazu przy ponownym trenowaniu – do walidacji w trakcie trenowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'IMG01' AND CODE_ID = 'IMG01002' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Domyślny', CODE_DESC = 'Domyślny', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'IMGMAPINFO' AND CODE_ID = 'DEFAULT' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Domyślny vLLM', CODE_DESC = 'Domyślny vLLM', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'IMGMAPINFO' AND CODE_ID = 'VLLM_DEFAULT' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Domyślny TEI', CODE_DESC = 'Domyślny TEI', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'IMGMAPINFO' AND CODE_ID = 'TEI_DEFAULT' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Domyślny Keylook', CODE_DESC = 'Domyślny Keylook', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'IMGMAPINFO' AND CODE_ID = 'KEYLOOK_DEFAULT' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Domyślny Embedding/Reranker', CODE_DESC = 'Domyślny Embedding/Reranker', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'IMGMAPINFO' AND CODE_ID = 'EMBEDDING_RERANKER_DEFAULT' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ obrazu', CODE_DESC = 'Typ obrazu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'IMGTY' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Niestandardowy (system)', CODE_DESC = 'Niestandardowy (system)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'IMGTY' AND CODE_ID = 'CUSTM' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Ogólne', CODE_DESC = 'Ogólne', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'IMGUSG' AND CODE_ID = 'ALL' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Produkcja', CODE_DESC = 'Produkcja', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'IMGUSG' AND CODE_ID = 'PRD' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'M_Ważność problemu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'IMPCLASS' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wysoka', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'IMPCLASS' AND CODE_ID = '01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Średnia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'IMPCLASS' AND CODE_ID = '02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Niska', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'IMPCLASS' AND CODE_ID = '03' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Import', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'IMPEX_TYPE' AND CODE_ID = 'IMPORT' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Branża', CODE_DESC = 'Branża', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'INDUSTRYCLAS' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Elektronika', CODE_DESC = 'Elektronika', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'INDUSTRYCLAS' AND CODE_ID = '01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Finanse', CODE_DESC = 'Finanse', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'INDUSTRYCLAS' AND CODE_ID = '03' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Produkcja', CODE_DESC = 'Produkcja', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'INDUSTRYCLAS' AND CODE_ID = '04' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Logistyka', CODE_DESC = 'Logistyka', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'INDUSTRYCLAS' AND CODE_ID = '06' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Dystrybucja', CODE_DESC = 'Dystrybucja', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'INDUSTRYCLAS' AND CODE_ID = '07' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Telekomunikacja', CODE_DESC = 'Telekomunikacja', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'INDUSTRYCLAS' AND CODE_ID = '08' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Chemia', CODE_DESC = 'Chemia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'INDUSTRYCLAS' AND CODE_ID = '09' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Transport', CODE_DESC = 'Transport', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'INDUSTRYCLAS' AND CODE_ID = '10' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Inne', CODE_DESC = 'Inne', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'INDUSTRYCLAS' AND CODE_ID = '99' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Ponów', CODE_DESC = 'Ponów', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'INFERENVSTAT' AND CODE_ID = 'RENEW' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Przygotowywanie', CODE_DESC = 'Przygotowywanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'INFERENVSTAT' AND CODE_ID = 'PREPARE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Przetwarzanie', CODE_DESC = 'Przetwarzanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'INFERENVSTAT' AND CODE_ID = 'MAKE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Gotowe', CODE_DESC = 'Gotowe', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'INFERENVSTAT' AND CODE_ID = 'READY' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Tworzenie', CODE_DESC = 'Tworzenie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'INFERMODSTAT' AND CODE_ID = 'SUCCESS' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Importowanie', CODE_DESC = 'Importowanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'INFERMODSTAT' AND CODE_ID = 'IMPORTING' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'SUKCES', CODE_DESC = 'SUKCES', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'INFERRUNRST' AND CODE_ID = 'SUCCESS' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'BŁĄD', CODE_DESC = 'BŁĄD', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'INFERRUNRST' AND CODE_ID = 'ERROR' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'POMINIĘTO', CODE_DESC = 'POMINIĘTO', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'INFERRUNRST' AND CODE_ID = 'PASS' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'W TOKU', CODE_DESC = 'W TOKU', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'INFERRUNRST' AND CODE_ID = 'PROCESS' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'START', CODE_DESC = 'START', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'INFERRUNRST' AND CODE_ID = 'START' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'NIEPOWODZENIE', CODE_DESC = 'NIEPOWODZENIE', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'INFERRUNRST' AND CODE_ID = 'FAIL' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Tworzenie', CODE_DESC = 'Tworzenie zasobów do trenowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'INFSCHSTAT' AND CODE_ID = '04' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Automatyczne zatrzymanie', CODE_DESC = 'Zatrzymano automatycznie z powodu przekroczenia limitu czasu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'INFSCHSTAT' AND CODE_ID = '05' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'SUKCES', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'INFSVCDPLRES' AND CODE_ID = 'SUCCESS' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'NIEPOWODZENIE', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'INFSVCDPLRES' AND CODE_ID = 'FAIL' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'ANULOWANO', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'INFSVCDPLRES' AND CODE_ID = 'CANCEL' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'START', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'INFSVCDPLRES' AND CODE_ID = 'START' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Nieustawione', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'INFTOPOSPRD' AND CODE_ID = 'NOT_SET' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Tryb Soft', CODE_DESC = 'Repliki są rozmieszczane możliwie równomiernie; jeśli jednak pełne wyrównanie nie jest możliwe z powodu ograniczeń zasobów lub innych czynników, wdrożenie wskazanej liczby replik jest kontynuowane przy minimalizacji różnic w liczbie replik między węzłami', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'INFTOPOSPRD' AND CODE_ID = 'SCHEDULE_ANYWAY' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Tryb Strict', CODE_DESC = 'Gdy warunki rozproszenia nie mogą zostać spełnione i równomierne rozmieszczenie jest niemożliwe, kolejne repliki nie są wdrażane', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'INFTOPOSPRD' AND CODE_ID = 'DO_NOT_SCHEDULE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Ograniczenia rozproszenia topologii', CODE_DESC = 'Ustawienia sterujące równomiernym rozmieszczeniem wielu replik na dostępnych węzłach w klastrze', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'INFTOPOSPRD' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Ogólne', CODE_DESC = 'Grupa instancji ogólnego przeznaczenia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'INSTCATEGORY' AND CODE_ID = '01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Obliczeniowe', CODE_DESC = 'Grupa instancji zoptymalizowanych obliczeniowo', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'INSTCATEGORY' AND CODE_ID = '02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Pamięć masowa', CODE_DESC = 'Grupa instancji zoptymalizowanych pod kątem pamięci masowej', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'INSTCATEGORY' AND CODE_ID = '05' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'M_Status problemu', CODE_DESC = 'Status problemu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ISSUERPOGESS' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'W toku', CODE_DESC = 'Problem w toku', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ISSUERPOGESS' AND CODE_ID = '02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Rozwiązano', CODE_DESC = 'Problem rozwiązany', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ISSUERPOGESS' AND CODE_ID = '03' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'M_Typ problemu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ISSUETP' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Komunikacja', CODE_DESC = 'Komunikacja', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ISSUETP' AND CODE_ID = '006' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Standaryzacja', CODE_DESC = 'Standaryzacja', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ISSUETP' AND CODE_ID = '010' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wydajność', CODE_DESC = 'Wydajność', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ISSUETP' AND CODE_ID = '011' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Sprzęt', CODE_DESC = 'Sprzęt', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ISSUETP' AND CODE_ID = '012' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Test', CODE_DESC = 'Test', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ISSUETP' AND CODE_ID = '013' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Inne', CODE_DESC = 'Inne', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ISSUETP' AND CODE_ID = '014' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Równoległe', CODE_DESC = 'Równoległe uruchamianie zadań', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'JOBRUNTYPE' AND CODE_ID = 'LL' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Trenowanie', CODE_DESC = 'Trenowanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'JOBUSAGE' AND CODE_ID = 'TRAIN' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Konwersja modelu', CODE_DESC = 'Konwersja modelu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'JOBUSAGE' AND CODE_ID = 'CVT' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'godzina', CODE_DESC = 'godzina', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLBATCHPERID' AND CODE_ID = 'H' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'tydzień', CODE_DESC = 'tydzień', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLBATCHPERID' AND CODE_ID = 'W' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'miesiąc (wybrany tydzień)', CODE_DESC = 'Miesiąc (wybrany tydzień)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLBATCHPERID' AND CODE_ID = 'MW' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Program', CODE_DESC = 'Dostarczony kod źródłowy', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLCHKPROG' AND CODE_ID = 'SOURCE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Usunięcie dokumentu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLDELREQTYPE' AND CODE_ID = 'DIRECT' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Ręczne usunięcie dokumentu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLDELREQTYPE' AND CODE_ID = 'MANUAL' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Usunięcie dokumentu źródłowego', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLDELREQTYPE' AND CODE_ID = 'ORIGIN' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'W toku', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLDELSTATUS' AND CODE_ID = '00' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Dodatkowe atrybuty metadanych zbierania dokumentów', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLDOCATTR' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Atrybut 1', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLDOCATTR' AND CODE_ID = '01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Atrybut 2', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLDOCATTR' AND CODE_ID = '02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Sprawdzono', CODE_DESC = 'Sprawdzono', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLDOCSTATUS' AND CODE_ID = 'C' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Niewykonano', CODE_DESC = 'Niewykonano', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLDOCSTATUS' AND CODE_ID = 'P' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Oczekiwanie', CODE_DESC = 'Oczekiwanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLJOBSTAS' AND CODE_ID = '04' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Automatyczne zatrzymanie', CODE_DESC = 'Zatrzymano automatycznie z powodu przekroczenia limitu czasu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLJOBSTAS' AND CODE_ID = '05' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Koreański', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLLANG' AND CODE_ID = 'kor' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Angielski', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLLANG' AND CODE_ID = 'eng' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Chiński', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLLANG' AND CODE_ID = 'zho' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Polski', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLLANG' AND CODE_ID = 'pol' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Japoński', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLLANG' AND CODE_ID = 'jpn' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Niemiecki', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLLANG' AND CODE_ID = 'deu' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Pełne ładowanie', CODE_DESC = 'Pełne ładowanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLLOADTYPE' AND CODE_ID = 'ALL' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Strukturyzacja', CODE_DESC = 'Strukturyzacja', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLPARCUSTYPE' AND CODE_ID = 'HR' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Parsowanie + strukturyzacja', CODE_DESC = 'Parsowanie + strukturyzacja', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLPARCUSTYPE' AND CODE_ID = 'UH' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Program', CODE_DESC = 'Kod źródłowy', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLPARPROG' AND CODE_ID = 'SOURCE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Metadane parsera', CODE_DESC = 'Metadane parsera', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLPARSERMETA' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Oczekiwanie', CODE_DESC = 'Oczekiwanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'KLPIPELINE01' AND CODE_ID = 'KLPIPELINE01001' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Dostrajanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMDATACLSF' AND CODE_ID = 'LLMDATACLSF01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Generowanie', CODE_DESC = 'Generowanie zbioru danych LLM', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMDATASTAT' AND CODE_ID = 'LLMDATASTAT01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wygenerowano', CODE_DESC = 'Wygenerowano zbiór danych LLM', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMDATASTAT' AND CODE_ID = 'LLMDATASTAT03' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Rejestrowanie', CODE_DESC = 'Wdrażanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMDPLYSTAT' AND CODE_ID = 'LLMDPLYSTAT01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Duplikowanie', CODE_DESC = 'Duplikowanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMDUPLSTAT' AND CODE_ID = 'LLMDUPLSTAT01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zduplikowano', CODE_DESC = 'Zduplikowano', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMDUPLSTAT' AND CODE_ID = 'LLMDUPLSTAT02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wbudowane zbiory danych', CODE_DESC = 'Ocena z użyciem wbudowanych zbiorów danych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMEVALDATA' AND CODE_ID = 'BUILTIN' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Ocenianie', CODE_DESC = 'Ocenianie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMEVALSTAT' AND CODE_ID = 'LLMEVALSTAT02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Oceniono', CODE_DESC = 'Oceniono', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMEVALSTAT' AND CODE_ID = 'LLMEVALSTAT03' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Nie dotyczy', CODE_DESC = 'Nie dotyczy', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMEVALSTAT' AND CODE_ID = 'LLMEVALSTAT06' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Flick finansowy', CODE_DESC = 'llm.ops.eval.LLMEVALTP37', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMEVALTP' AND CODE_ID = 'LLMEVALTP37' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Umiejętności konwersacyjne', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMEVALTPGRP' AND CODE_ID = 'LLMEVALTPGRP04' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Rozumienie długiego kontekstu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMEVALTPGRP' AND CODE_ID = 'LLMEVALTPGRP06' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wiedza ogólna', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMEVALTPGRP' AND CODE_ID = 'LLMEVALTPGRP08' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Specjalizacja dziedzinowa', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMEVALTPGRP' AND CODE_ID = 'LLMEVALTPGRP09' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wiedza ogólna', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMEVALTPGRP' AND CODE_ID = 'LLMEVALTPGRP10' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Specjalizacja dziedzinowa', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMEVALTPGRP' AND CODE_ID = 'LLMEVALTPGRP11' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Specjalizacja dziedzinowa', CODE_DESC = 'Podelementy można wybrać wyłącznie samodzielnie; wybranie innego elementu oceny w tym samym czasie spowoduje ich automatyczne odznaczenie.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMEVALTPGRP' AND CODE_ID = 'LLMEVALTPGRP12' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Inne', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMEVALTPGRP' AND CODE_ID = 'LLMEVALTPGRP99' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wyodrębnianie', CODE_DESC = 'Wyodrębnianie zbioru danych LLM', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMEXTSTAT' AND CODE_ID = 'LLMEXTSTAT01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wyodrębniono', CODE_DESC = 'Wyodrębniono zbiór danych LLM', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMEXTSTAT' AND CODE_ID = 'LLMEXTSTAT02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wyodrębniono częściowo', CODE_DESC = 'Częściowe wyodrębnienie zbioru danych LLM', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMEXTSTAT' AND CODE_ID = 'LLMEXTSTAT05' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Skonfigurowano', CODE_DESC = 'Skonfigurowano', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMHEVALSTAT' AND CODE_ID = 'LLMHEVALSTAT01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Sfinalizowano', CODE_DESC = 'Sfinalizowano', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMHEVALSTAT' AND CODE_ID = 'LLMHEVALSTAT02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wnioskowanie', CODE_DESC = 'Wnioskowanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMHEVALSTAT' AND CODE_ID = 'LLMHEVALSTAT03' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wnioskowanie zakończone', CODE_DESC = 'Wnioskowanie zakończone', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMHEVALSTAT' AND CODE_ID = 'LLMHEVALSTAT05' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Ocenianie', CODE_DESC = 'Ocenianie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMHEVALSTAT' AND CODE_ID = 'LLMHEVALSTAT07' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Oceniono', CODE_DESC = 'Oceniono', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMHEVALSTAT' AND CODE_ID = 'LLMHEVALSTAT08' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Model LLM', CODE_DESC = 'Model LLM', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMHEVALTGT' AND CODE_ID = 'LLMHEVALTGT01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Model On-Premise', CODE_DESC = 'Model On-Premise', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMHEVMLDTP' AND CODE_ID = 'LLMHEVMLDTP02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'W toku', CODE_DESC = 'W toku', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMHEVNFSTAT' AND CODE_ID = 'LLMHEVNFSTAT02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Model Embedding', CODE_DESC = 'Model Embedding', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMHPGRP' AND CODE_ID = 'LLMHPGRP05' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Inne', CODE_DESC = 'Nieskategoryzowane', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMHPGRP' AND CODE_ID = 'LLMHPGRP99' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Ranga modułu sieci LoRA', CODE_DESC = 'Ranga modułu sieci LoRA', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMHYPPARAM' AND CODE_ID = 'LLMHYPPARAM_01_6' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Współczynnik dropout neuronów zapobiegający przeuczeniu sieci LoRA', CODE_DESC = 'Współczynnik dropout neuronów zapobiegający przeuczeniu sieci LoRA', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMHYPPARAM' AND CODE_ID = 'LLMHYPPARAM_01_8' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Strategia zmiany learning rate', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMHYPPARAM' AND CODE_ID = 'LLMHYPPARAM_02_6' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Łączna liczba zapisywanych checkpointów', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMHYPPARAM' AND CODE_ID = 'LLMHYPPARAM_02_20' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Loss używany do trenowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMHYPPARAM' AND CODE_ID = 'LLMHYPPARAM_03_2' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Serwer vLLM modelu Extraction', CODE_DESC = 'Serwer vLLM modelu Extraction', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMINFTP' AND CODE_ID = 'LLMINFTP10' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Górna granica skumulowanego rozkładu prawdopodobieństwa, którą model uwzględnia przy wyborze następnego słowa.', CODE_DESC = 'Górna granica skumulowanego rozkładu prawdopodobieństwa, którą model uwzględnia przy wyborze następnego słowa.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMMDLPARAM' AND CODE_ID = '14' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Górna granica skumulowanego rozkładu prawdopodobieństwa, którą model uwzględnia przy wyborze następnego słowa.', CODE_DESC = 'Górna granica skumulowanego rozkładu prawdopodobieństwa, którą model uwzględnia przy wyborze następnego słowa.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMMDLPARAM' AND CODE_ID = '4' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Liczba kandydatów z pierwszego etapu retrieval przekazywanych do rerankera.', CODE_DESC = 'First-stage retrieval candidates fed to reranker.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMMDLPARAM' AND CODE_ID = '11' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Model Foundation', CODE_DESC = 'Model Foundation', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMMODELTP' AND CODE_ID = 'LLMMODELTP01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Model dostrojony', CODE_DESC = 'Model dostrojony', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMMODELTP' AND CODE_ID = 'LLMMODELTP02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Model', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMMTRGRP' AND CODE_ID = 'SVC' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Kryteria wyszukiwania modeli', CODE_DESC = 'Kryteria wyszukiwania w menu modeli LLMOps', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMODELSCH' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Najnowsze', CODE_DESC = 'Najnowsze', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMODELSCH' AND CODE_ID = 'LASTUPDTIME' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Status modelu', CODE_DESC = 'Status modelu LLMOps', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMODELSTAT' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wytrenowano', CODE_DESC = 'Wytrenowano', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMODELSTAT' AND CODE_ID = 'LLMODELSTAT01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wdrażanie', CODE_DESC = 'Wdrażanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMODELSTAT' AND CODE_ID = 'LLMODELSTAT04' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wdrożono', CODE_DESC = 'Wdrożono', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMODELSTAT' AND CODE_ID = 'LLMODELSTAT03' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Przetestowano', CODE_DESC = 'Przetestowano', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMODELSTAT' AND CODE_ID = 'LLMODELSTAT02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Rejestrowanie', CODE_DESC = 'Rejestrowanie modelu bazowego LLMOps', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMREGSTAT' AND CODE_ID = 'LLMREGSTAT03' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Model LLM', CODE_DESC = 'Model LLM', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMSUBMDLTP' AND CODE_ID = 'LLM' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'PTQ (bez kalibracji)', CODE_DESC = 'PTQ (bez kalibracji)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMTECH' AND CODE_ID = 'LLMTECH24' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'PTQ (z kalibracją)', CODE_DESC = 'PTQ (z kalibracją)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMTECH' AND CODE_ID = 'LLMTECH25' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Pretrening', CODE_DESC = 'Pretrening', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMTECHGROUP' AND CODE_ID = 'LLMTECHGROUP01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Dostrajanie', CODE_DESC = 'Dostrajanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMTECHGROUP' AND CODE_ID = 'LLMTECHGROUP02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Optymalizacja preferencji', CODE_DESC = 'Optymalizacja preferencji', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMTECHGROUP' AND CODE_ID = 'LLMTECHGROUP03' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Destylacja wiedzy', CODE_DESC = 'Destylacja wiedzy', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMTECHGROUP' AND CODE_ID = 'LLMTECHGROUP04' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Kwantyzacja', CODE_DESC = 'Kwantyzacja', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMTECHGROUP' AND CODE_ID = 'LLMTECHGROUP06' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Inne', CODE_DESC = 'Nieskategoryzowane', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMTECHGROUP' AND CODE_ID = 'LLMTECHGROUP99' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Status trenowania', CODE_DESC = 'Status trenowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMTRAIN01' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wytrenowano', CODE_DESC = 'Wytrenowano', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMTRAIN01' AND CODE_ID = 'LLMTRAIN01003' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Potwierdzanie modelu', CODE_DESC = 'Potwierdzanie modelu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMTRAIN01' AND CODE_ID = 'LLMTRAIN01007' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Potwierdzono model', CODE_DESC = 'Potwierdzono model', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LLMTRAIN01' AND CODE_ID = 'LLMTRAIN01006' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Stabilne', CODE_DESC = 'Stabilne', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LOADSTAT' AND CODE_ID = 'STABLE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Krytyczne', CODE_DESC = 'Krytyczne', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LOADSTAT' AND CODE_ID = 'FATAL' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Gotowe', CODE_DESC = 'Gotowe', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LOADSTAT' AND CODE_ID = 'READY' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Prompt instancji', CODE_DESC = 'Prompt instancji', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LVMHYPPARAM' AND CODE_ID = 'LVMHYPPARAM_01_2' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Słowo wyzwalające', CODE_DESC = 'Słowo wyzwalające', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LVMHYPPARAM' AND CODE_ID = 'LVMHYPPARAM_01_4' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Learning rate UNet', CODE_DESC = 'Learning rate UNet', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LVMHYPPARAM' AND CODE_ID = 'LVMHYPPARAM_01_8' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Learning rate enkodera tekstu', CODE_DESC = 'Learning rate enkodera tekstu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LVMHYPPARAM' AND CODE_ID = 'LVMHYPPARAM_01_9' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Epoki', CODE_DESC = 'Epoki', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LVMHYPPARAM' AND CODE_ID = 'LVMHYPPARAM_01_10' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Górna granica skumulowanego rozkładu prawdopodobieństwa, którą model uwzględnia przy wyborze następnego słowa.', CODE_DESC = 'Górna granica skumulowanego rozkładu prawdopodobieństwa, którą model uwzględnia przy wyborze następnego słowa.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LVMMDLPARAM' AND CODE_ID = '4' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Dostępny', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LVMODELAVL' AND CODE_ID = 'AVAILABLE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Nieużywany', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LVMODELAVL' AND CODE_ID = 'UNUSED' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Brak uprawnień', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LVMODELAVL' AND CODE_ID = 'NOAUTH' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Inny klaster', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LVMODELAVL' AND CODE_ID = 'DIFFCLS' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Kryteria wyszukiwania modeli', CODE_DESC = 'Kryteria wyszukiwania w menu modeli LVMOps', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LVMODELSCH' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Najnowsze', CODE_DESC = 'Najnowsze', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LVMODELSCH' AND CODE_ID = 'LASTUPDTIME' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Status modelu', CODE_DESC = 'Status modelu LVMOps', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LVMODELSTAT' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wytrenowano', CODE_DESC = 'Wytrenowano', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LVMODELSTAT' AND CODE_ID = 'LVMODELSTAT01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wdrażanie', CODE_DESC = 'Wdrażanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LVMODELSTAT' AND CODE_ID = 'LVMODELSTAT04' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wdrożono', CODE_DESC = 'Wdrożono', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LVMODELSTAT' AND CODE_ID = 'LVMODELSTAT03' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Przetestowano', CODE_DESC = 'Przetestowano', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LVMODELSTAT' AND CODE_ID = 'LVMODELSTAT02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wytrenowano', CODE_DESC = 'Wytrenowano', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LVMTRAIN01' AND CODE_ID = 'LVMTRAIN01003' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Potwierdzanie modelu', CODE_DESC = 'Potwierdzanie modelu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LVMTRAIN01' AND CODE_ID = 'LVMTRAIN01007' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Potwierdzono model', CODE_DESC = 'Potwierdzono model', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'LVMTRAIN01' AND CODE_ID = 'LVMTRAIN01006' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Planowanie produktu', CODE_DESC = 'Planowanie produktu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MCPSRVCTGR' AND CODE_ID = '2' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Marketing/Sprzedaż', CODE_DESC = 'Marketing/Sprzedaż', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MCPSRVCTGR' AND CODE_ID = '3' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'HR/Administracja', CODE_DESC = 'HR/Administracja', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MCPSRVCTGR' AND CODE_ID = '5' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wykrywanie anomalii', CODE_DESC = 'Wykrywanie anomalii', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MDLDASHTYPE' AND CODE_ID = 'anomaly_detection' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Model LLM', CODE_DESC = 'Model LLM', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MDLSUBTP' AND CODE_ID = 'MDLSUBTP01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Bazowy model Embedding', CODE_DESC = 'Bazowy model Embedding', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MDLSUBTP' AND CODE_ID = 'MDLSUBTP02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Model Merge', CODE_DESC = 'Model Merge', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MDLSUBTP' AND CODE_ID = 'MDLSUBTP03' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Model Teacher', CODE_DESC = 'Model Teacher', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MDLSUBTP' AND CODE_ID = 'MDLSUBTP04' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Model bazowy', CODE_DESC = 'Model bazowy', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MDLSUBTP' AND CODE_ID = 'MDLSUBTP05' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Model Chat', CODE_DESC = 'Model Chat', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MDLSUBTP' AND CODE_ID = 'MDLSUBTP06' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Administrator', CODE_DESC = 'Administrator', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MEMBERAUTH' AND CODE_ID = 'ADMIN' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Deweloper', CODE_DESC = 'Deweloper', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MEMBERAUTH' AND CODE_ID = 'ANALYST' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Przeglądający', CODE_DESC = 'Przeglądający', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MEMBERAUTH' AND CODE_ID = 'VIEWER' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Nie dotyczy', CODE_DESC = 'Nie dotyczy', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MEMBERAUTH' AND CODE_ID = 'NONE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Prompt', CODE_DESC = 'Prompt AI', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'METERINGZONE' AND CODE_ID = 'PMT' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Strefa pomiaru', CODE_DESC = 'Strefa pomiaru', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'METERINGZONE' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Produkcja', CODE_DESC = 'AI Service – produkcja', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'METERINGZONE' AND CODE_ID = 'INF' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Prompt', CODE_DESC = 'Prompt', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'METERING_ENV' AND CODE_ID = 'PMT' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Model dostrojony', CODE_DESC = 'Model dostrojony', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'METERING_ENV' AND CODE_ID = 'MODEL' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = '30 dni', CODE_DESC = '30 dni', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'METRIC_KEEP' AND CODE_ID = 'period' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Samouczek', CODE_DESC = 'Samouczek', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MNLTY' AND CODE_ID = 'TTRL' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Przydatne strony', CODE_DESC = 'Informacje o przydatnych stronach', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MNLTY' AND CODE_ID = 'USFSITE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Nowe trenowanie', CODE_DESC = 'Klasa modelu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MODELCLASS' AND CODE_ID = 'GENERIC' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Ponowne trenowanie', CODE_DESC = 'Klasa modelu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MODELCLASS' AND CODE_ID = 'CUSTOM' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wielojęzyczny', CODE_DESC = 'Wielojęzyczny', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MODELMETA' AND CODE_ID = 'MODELMETA0101' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Ogólne', CODE_DESC = 'Ogólne', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MODELMETA' AND CODE_ID = 'MODELMETA0201' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Ogólne', CODE_DESC = 'Ogólne', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MODELMETA' AND CODE_ID = 'MODELMETA0301' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Koreański', CODE_DESC = 'Koreański', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MODELMETA' AND CODE_ID = 'MODELMETA0102' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Finanse', CODE_DESC = 'Finanse', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MODELMETA' AND CODE_ID = 'MODELMETA0202' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Angielski', CODE_DESC = 'Angielski', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MODELMETA' AND CODE_ID = 'MODELMETA0103' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Edukacja', CODE_DESC = 'Edukacja', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MODELMETA' AND CODE_ID = 'MODELMETA0203' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Streszczanie', CODE_DESC = 'Streszczanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MODELMETA' AND CODE_ID = 'MODELMETA0303' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Język', CODE_DESC = 'Język', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MODELMETATP' AND CODE_ID = 'MODELMETATP01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Domena', CODE_DESC = 'Domena', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MODELMETATP' AND CODE_ID = 'MODELMETATP02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Specjalizacja', CODE_DESC = 'Specjalizacja', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MODELMETATP' AND CODE_ID = 'MODELMETATP03' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Przeznaczenie', CODE_DESC = 'Przeznaczenie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MODELMETATP' AND CODE_ID = 'MODELMETATP05' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Konwertowanie', CODE_DESC = 'Konwertowanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MODELOPT01' AND CODE_ID = 'MODELOPT01003' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Skonwertowano', CODE_DESC = 'Skonwertowano', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MODELOPT01' AND CODE_ID = 'MODELOPT01005' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Rejestracja modelu', CODE_DESC = 'Rejestracja modelu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MODELREG' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'M_Status modelu', CODE_DESC = 'Status modelu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MODELSTATUS' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wbudowany model systemowy', CODE_DESC = 'Typ modelu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'MODELTY' AND CODE_ID = 'S' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Nowy', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'NODESTAT' AND CODE_ID = 'NEW' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Start', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'NOTIFYDTL' AND CODE_ID = 'STT' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zatrzymanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'NOTIFYDTL' AND CODE_ID = 'STP' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zatwierdzono', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'NOTIFYDTL' AND CODE_ID = 'APR' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Przywrócono', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'NOTIFYDTL' AND CODE_ID = 'RCV' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wyłączono', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'NOTIFYDTL' AND CODE_ID = 'DIS' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Metoda powiadamiania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'NOTIFYMETHOD' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'E-mail', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'NOTIFYMETHOD' AND CODE_ID = 'MAIL' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Harmonogramowanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'NOTIFYTYPE' AND CODE_ID = 'SC' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Powiadomienie o niezgodności instancji', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'NOTITASK' AND CODE_ID = 'INSTINC' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zakończono', CODE_DESC = 'Zakończono', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PJTDPLYSTTS' AND CODE_ID = 'TERMINATE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ pliku pakietu wnioskowania', CODE_DESC = 'Typ pliku pakietu wnioskowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PKGFILECD' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Metadane', CODE_DESC = 'Plik META JSON pakietu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PKGFILECD' AND CODE_ID = 'META' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Kod źródłowy', CODE_DESC = 'Źródło modelu deweloperskiego', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PKGFILECD' AND CODE_ID = 'SRC' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Plik referencyjny', CODE_DESC = 'Plik referencyjny', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PKGFILECD' AND CODE_ID = 'REF' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Oryginalny plik binarny', CODE_DESC = 'Oryginalny plik binarny', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PKGFILECD' AND CODE_ID = 'BASE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Skonwertowany plik binarny', CODE_DESC = 'Skonwertowany plik binarny', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PKGFILECD' AND CODE_ID = 'CNVRT' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Obraz', CODE_DESC = 'Plik obrazu Docker', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PKGFILECD' AND CODE_ID = 'IMG' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zarejestrowano', CODE_DESC = 'Nowa rejestracja pakietu wnioskowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PKGHISTTYPE' AND CODE_ID = 'NW' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zmieniono', CODE_DESC = 'Zmiana informacji o pakiecie wnioskowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PKGHISTTYPE' AND CODE_ID = 'MD' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Pobrano', CODE_DESC = 'Pobranie pliku pakietu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PKGHISTTYPE' AND CODE_ID = 'DL' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wygasło', CODE_DESC = 'Upłynął okres przechowywania pakietu wnioskowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PKGHISTTYPE' AND CODE_ID = 'EX' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Usunięto', CODE_DESC = 'Ręczne usunięcie pakietu wnioskowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PKGHISTTYPE' AND CODE_ID = 'RM' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'W toku', CODE_DESC = 'Zapisywanie obrazu z Docker Registry', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PKGIMGSTAT' AND CODE_ID = 'SV' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Status pakietu', CODE_DESC = 'Kod statusu pakietu wnioskowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PKGSTAT' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Nowo dodany', CODE_DESC = 'Nowo utworzony pakiet', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PKGSTAT' AND CODE_ID = 'NEW' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'W toku', CODE_DESC = 'Oczekiwanie na zapis obrazu Docker', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PKGSTAT' AND CODE_ID = 'IMG' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Platforma MLDL', CODE_DESC = 'Platforma MLDL', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PLATTY' AND CODE_ID = 'DLP' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Trenowanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PLATTY' AND CODE_ID = 'TRAIN' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Model', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PLATTY' AND CODE_ID = 'MODEL' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Status poda', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PODSTATUS' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Powodzenie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PODSTATUS' AND CODE_ID = 'SUCCEEDED' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Administrator', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PRJMEMROLE' AND CODE_ID = 'Admin' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Deweloper', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PRJMEMROLE' AND CODE_ID = 'Analyst' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Przeglądający', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PRJMEMROLE' AND CODE_ID = 'Viewer' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Czat', CODE_DESC = 'czat', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PROMPTCTGR' AND CODE_ID = '1' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Ekstrakcja', CODE_DESC = 'ekstrakcja', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PROMPTCTGR' AND CODE_ID = '4' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Pisanie', CODE_DESC = 'pisanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PROMPTCTGR' AND CODE_ID = '5' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Opinia', CODE_DESC = 'opinia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PROMPTCTGR' AND CODE_ID = '6' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Przepisanie promptu', CODE_DESC = 'Przepisanie promptu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PROMPTCTGR' AND CODE_ID = '8' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Protokół', CODE_DESC = 'Protokół', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PROTOCOL' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Adnotacja Proxy', CODE_DESC = 'Lista często używanych ustawień Annotation w Ingress.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PROXYANNOT' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Włącz buforowanie proxy', CODE_DESC = 'Status aktywacji buforowania Nginx. Po włączeniu odpowiedzi otrzymane z backendu są przechowywane w pamięci i nie są przekazywane do klienta, dopóki cała odpowiedź nie zostanie zbuforowana.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'PROXYANNOT' AND CODE_ID = 'proxy-buffering' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Start', CODE_DESC = 'Start', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'QRTZEXECSTAT' AND CODE_ID = 'START' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Przerwano', CODE_DESC = 'Przerwano', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'QRTZEXECSTAT' AND CODE_ID = 'VETOED' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Powiadomienie', CODE_DESC = 'Powiadomienie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'QRTZJOPGRP' AND CODE_ID = 'NOTIFICATION' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Alert Risk Center', CODE_DESC = 'Alert monitorowania progów Risk Center', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'QRTZJOPGRP' AND CODE_ID = 'RISKCENTER' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Model Foundation', CODE_DESC = 'Model Foundation', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'REFMDLTP' AND CODE_ID = 'REFMDLTP01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Model dostrojony', CODE_DESC = 'Model dostrojony', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'REFMDLTP' AND CODE_ID = 'REFMDLTP02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Sprawdź rejestrującego', CODE_DESC = 'Sprawdź rejestrującego', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'REGUSERAUTH' AND CODE_ID = 'Y' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Nie dotyczy', CODE_DESC = 'Nie dotyczy', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'REGUSERAUTH' AND CODE_ID = 'N' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Przyjęto', CODE_DESC = 'Przyjęto', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'REPLYSTAT' AND CODE_ID = 'N' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Status odpowiedzi', CODE_DESC = 'Status postępu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'REPLYSTAT' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Przetwarzanie', CODE_DESC = 'Przetwarzanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'REPLYSTAT' AND CODE_ID = 'I' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zmiana rozmiaru obrazu', CODE_DESC = 'Zmiana rozmiaru obrazu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'RESIZE' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Raz', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'REVSCHCYCLE' AND CODE_ID = '01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Codziennie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'REVSCHCYCLE' AND CODE_ID = '02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Co tydzień', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'REVSCHCYCLE' AND CODE_ID = '03' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Co miesiąc', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'REVSCHCYCLE' AND CODE_ID = '4' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Start', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'REVTYPE' AND CODE_ID = 'START' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zatrzymanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'REVTYPE' AND CODE_ID = 'STOP' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Strategia routingu', CODE_DESC = 'Strategia routingu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ROUTE_ST' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Na podstawie promptu', CODE_DESC = 'Routing na podstawie promptu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ROUTE_ST' AND CODE_ID = '01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Na podstawie równoważenia obciążenia', CODE_DESC = 'Routing na podstawie równoważenia obciążenia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ROUTE_ST' AND CODE_ID = '02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Strategia routingu', CODE_DESC = 'Strategia routingu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ROUTE_STGY_TYPE' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Domyślny', CODE_DESC = 'Na podstawie cech modelu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ROUTE_ST_TP' AND CODE_ID = '0101' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Rozdział losowy', CODE_DESC = 'Losowe równoważenie obciążenia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ROUTE_ST_TP' AND CODE_ID = '0201' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Rozdział na podstawie obciążenia', CODE_DESC = 'Równoważenie na podstawie obciążenia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ROUTE_ST_TP' AND CODE_ID = '0202' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Rozdział na podstawie opóźnienia', CODE_DESC = 'Równoważenie na podstawie opóźnienia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'ROUTE_ST_TP' AND CODE_ID = '0203' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Powtarzanie', CODE_DESC = 'Powtarzane okresowo', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'RSVCYCLE' AND CODE_ID = 'REPEAT' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Raz', CODE_DESC = 'Wykonywane tylko raz', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'RSVCYCLE' AND CODE_ID = 'ONCE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zarejestrowano', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'RSVHISTTYPE' AND CODE_ID = 'INSERT' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zmieniono harmonogram', CODE_DESC = 'Zmieniono harmonogram', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'RSVHISTTYPE' AND CODE_ID = 'RESCHEDULE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Pominięto', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'RSVSTATUS' AND CODE_ID = 'PASSED' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wyłączono', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'RSVSTATUS' AND CODE_ID = 'DISABLED' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Klaster', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'RSVTARGET' AND CODE_ID = 'CLST' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Model', CODE_DESC = 'Model', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'RUNLOCTYPE' AND CODE_ID = 'MO' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Pominięto', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'RUNRSTTYPE' AND CODE_ID = 'PASS' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Start', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'RUNRSTTYPE' AND CODE_ID = 'START' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'NOWY', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'RUNSTSTYPE' AND CODE_ID = 'NEW' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'UTWORZENIE', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'RUNSTSTYPE' AND CODE_ID = 'CREATE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'START', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'RUNSTSTYPE' AND CODE_ID = 'START' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'ZATRZYMANIE', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'RUNSTSTYPE' AND CODE_ID = 'STOP' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'USUNIĘCIE', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'RUNSTSTYPE' AND CODE_ID = 'DELETE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'ODCZYT', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'RUNSTSTYPE' AND CODE_ID = 'RETRIEVE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'AKTUALIZACJA', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'RUNSTSTYPE' AND CODE_ID = 'UPDATE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'PRZYWRÓCENIE', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'RUNSTSTYPE' AND CODE_ID = 'STOP REFRESH' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'ZAPIS OBRAZU', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'RUNSTSTYPE' AND CODE_ID = 'IMGSAV' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'PRZYWRÓCENIE', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'RUNSTSTYPE' AND CODE_ID = 'RESET' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'WYMUSZONE ZATRZYMANIE', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'RUNSTSTYPE' AND CODE_ID = 'FORCE_STOP' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'START ZAPISU OBRAZU', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'RUNSTSTYPE' AND CODE_ID = 'IMGSAVSTART' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'KONIEC ZAPISU OBRAZU', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'RUNSTSTYPE' AND CODE_ID = 'IMGSAVEND' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'UAKTUALNIENIE', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'RUNSTSTYPE' AND CODE_ID = 'UPGRADE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'WYCOFANIE', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'RUNSTSTYPE' AND CODE_ID = 'ROLLBACK' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'START ZAPISU OBRAZU NIESTANDARDOWEGO', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'RUNSTSTYPE' AND CODE_ID = 'CUSTOMIMGSAVESTART' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'KONIEC ZAPISU OBRAZU NIESTANDARDOWEGO', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'RUNSTSTYPE' AND CODE_ID = 'CUSTOMIMGSAVEEND' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wygaśnięcie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'RUNTYPE' AND CODE_ID = 'EXPR' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Prompt', CODE_DESC = 'Prompt', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'R_MCP_TOOL' AND CODE_ID = 'prompt' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Start', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SCHHISTRSLT' AND CODE_ID = 'START' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Odroczono', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SCHHISTRSLT' AND CODE_ID = 'POSTPONE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Trenowanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SCHHISTTYPE' AND CODE_ID = 'TRAIN' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zatrzymanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SCHHISTTYPE' AND CODE_ID = 'STOP' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Certyfikat', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SECRETTYPSUB' AND CODE_ID = 'tls.crt' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Klucz', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SECRETTYPSUB' AND CODE_ID = 'tls.key' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'W toku', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SMJOBSTATUS' AND CODE_ID = 'IN_PROGRESS' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zatrzymywanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SMJOBSTATUS' AND CODE_ID = 'STOPPING' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'INFRA', CODE_DESC = 'INFRA', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SPAN_CTGR' AND CODE_ID = 'INFRA_IO' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'INNE', CODE_DESC = 'INNE', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SPAN_CTGR' AND CODE_ID = 'OTHER' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Podkategoria', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SUBCATEGORY' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Informacje', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SUBCATEGORY' AND CODE_ID = 'ADMIN' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Informacje', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SUBCATEGORY' AND CODE_ID = 'CLUSTER' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Informacje', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SUBCATEGORY' AND CODE_ID = 'DATASET' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Informacje', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SUBCATEGORY' AND CODE_ID = 'PROJECT' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Informacje', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SUBCATEGORY' AND CODE_ID = 'UNITMODEL' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Operacja potoku', CODE_DESC = 'Operacja potoku', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SUBCATEGORY' AND CODE_ID = 'KL_OPERATION' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Synteza zbioru danych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SUBCATEGORY' AND CODE_ID = 'SYNTHESIS' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wyodrębnianie zbioru danych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SUBCATEGORY' AND CODE_ID = 'EXTRACT' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Workflow', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SUBCATEGORY' AND CODE_ID = 'WORKFLOW' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wariacja', CODE_DESC = 'Variation', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SUBCATEGORY' AND CODE_ID = 'KL_VARIATION' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Harmonogram trenowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SUBCATEGORY' AND CODE_ID = 'RF_SCHEDULE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Serving routera', CODE_DESC = 'Serving routera', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SUBCATEGORY' AND CODE_ID = 'ROUTER_SERVING' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'M_Grupa usług', CODE_DESC = 'Grupa usług', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'SVCGRP' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = '5 minut temu', CODE_DESC = '5 minut temu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'TRACE_DUR' AND CODE_ID = '5m' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = '30 minut temu', CODE_DESC = '30 minut temu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'TRACE_DUR' AND CODE_ID = '30m' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = '1 godzinę temu', CODE_DESC = '1 godzinę temu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'TRACE_DUR' AND CODE_ID = '1h' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = '6 godzin temu', CODE_DESC = '6 godzin temu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'TRACE_DUR' AND CODE_ID = '6h' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = '24 godziny temu', CODE_DESC = '24 godziny temu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'TRACE_DUR' AND CODE_ID = '24h' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = '2 dni temu', CODE_DESC = '2 dni temu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'TRACE_DUR' AND CODE_ID = '2d' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = '3 dni temu', CODE_DESC = '3 dni temu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'TRACE_DUR' AND CODE_ID = '3d' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = '5 dni temu', CODE_DESC = '5 dni temu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'TRACE_DUR' AND CODE_ID = '5d' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = '7 dni temu', CODE_DESC = '7 dni temu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'TRACE_DUR' AND CODE_ID = '7d' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = '30 dni', CODE_DESC = '30 dni', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'TRACE_KEEP' AND CODE_ID = 'period' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'SUKCES', CODE_DESC = 'SUKCES', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'TRACE_STATUS' AND CODE_ID = 'unset' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'BŁĄD', CODE_DESC = 'BŁĄD', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'TRACE_STATUS' AND CODE_ID = 'error' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Przetwarzanie wstępne', CODE_DESC = 'Status trenowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'TRAIN01' AND CODE_ID = 'TRAIN01006' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wytrenowano', CODE_DESC = 'Status trenowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'TRAIN01' AND CODE_ID = 'TRAIN01003' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Brak snapshotu', CODE_DESC = 'Status trenowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'TRAIN01' AND CODE_ID = 'TRAIN01007' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Trenowanie', CODE_DESC = 'Typ wykresu trenowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'TRAIN02' AND CODE_ID = 'TRAIN02001' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Walidacja', CODE_DESC = 'Typ wykresu trenowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'TRAIN02' AND CODE_ID = 'TRAIN02002' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Tworzenie', CODE_DESC = 'Tworzenie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'TRAINARTSTAT' AND CODE_ID = 'TRAINARTSTAT01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Model Foundation', CODE_DESC = 'Model Foundation', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'TRNHISTCOL' AND CODE_ID = 'TRNHISTCOL05' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Model bazowy', CODE_DESC = 'Model bazowy', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'TRNHISTCOL' AND CODE_ID = 'TRNHISTCOL06' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Bazowy model Embedding', CODE_DESC = 'Bazowy model Embedding', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'TRNHISTCOL' AND CODE_ID = 'TRNHISTCOL07' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Metoda dostrajania', CODE_DESC = 'Metoda dostrajania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'TRNHISTCOL' AND CODE_ID = 'TRNHISTCOL11' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Model Foundation', CODE_DESC = 'Model Foundation', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'TRNMODELTP' AND CODE_ID = 'TRNMODELTP01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Model dostrojony', CODE_DESC = 'Model dostrojony', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'TRNMODELTP' AND CODE_ID = 'TRNMODELTP02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Oczekiwanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'TRNRSLTSTAT' AND CODE_ID = '1' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'M_Pilność problemu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'URGCLASS' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wysoka', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'URGCLASS' AND CODE_ID = '01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Średnia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'URGCLASS' AND CODE_ID = '02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Niska', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'URGCLASS' AND CODE_ID = '03' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Typ dostępu użytkownika', CODE_DESC = 'Typ dostępu użytkownika', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'USERACCESSTY' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Modyfikacja', CODE_DESC = 'Modyfikacja', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'USERACCESSTY' AND CODE_ID = 'U' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Tylko SAU', CODE_DESC = 'Tylko SAU', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'USERAUTH' AND CODE_ID = 'SAU' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Tylko SAU/CAU', CODE_DESC = 'Tylko SAU/CAU', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'USERAUTH' AND CODE_ID = 'CAU' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Nie dotyczy', CODE_DESC = 'Nie dotyczy', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'USERAUTH' AND CODE_ID = 'NONE' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Logowanie', CODE_DESC = 'Logowanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'USERCONNTY' AND CODE_ID = 'I' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wylogowanie', CODE_DESC = 'Wylogowanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'USERCONNTY' AND CODE_ID = 'O' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Nieużywane', CODE_DESC = 'Nieużywane', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'USEYN' AND CODE_ID = 'N' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Status weryfikacji', CODE_DESC = 'Status weryfikacji', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'VERIFYSTAT' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Weryfikowanie', CODE_DESC = 'Weryfikowanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'VERIFYSTAT' AND CODE_ID = 'VERIFYSTAT01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Zweryfikowano', CODE_DESC = 'Zweryfikowano', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'VERIFYSTAT' AND CODE_ID = 'VERIFYSTAT02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Weryfikacja hasha modelu', CODE_DESC = 'Weryfikacja hasha modelu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'VERIFYTYPE' AND CODE_ID = 'VERIFYTYPE02' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Weryfikacja rozszerzenia modelu', CODE_DESC = 'Weryfikacja rozszerzenia modelu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'VERIFYTYPE' AND CODE_ID = 'VERIFYTYPE03' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Test', CODE_DESC = 'Test', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'VMCP_STATUS' AND CODE_ID = 'TST' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Status modelu wizyjnego', CODE_DESC = 'Status modelu wizyjnego', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'VMODELSTAT' AND CODE_ID = 'ZZ' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Potwierdzono', CODE_DESC = 'Potwierdzono', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'VMODELSTAT' AND CODE_ID = 'VMODELSTAT01' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wdrożono', CODE_DESC = 'Wdrożono', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'VMODELSTAT' AND CODE_ID = 'VMODELSTAT03' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Poniedziałek', CODE_DESC = 'Poniedziałek', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'WEEK' AND CODE_ID = '0' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Wtorek', CODE_DESC = 'Wtorek', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'WEEK' AND CODE_ID = '1' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Środa', CODE_DESC = 'Środa', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'WEEK' AND CODE_ID = '2' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Czwartek', CODE_DESC = 'Czwartek', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'WEEK' AND CODE_ID = '3' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Piątek', CODE_DESC = 'Piątek', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'WEEK' AND CODE_ID = '4' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Sobota', CODE_DESC = 'Sobota', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'WEEK' AND CODE_ID = '5' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'Niedziela', CODE_DESC = 'Niedziela', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'WEEK' AND CODE_ID = '6' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'pon.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'WEEKCODE' AND CODE_ID = '0' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'wt.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'WEEKCODE' AND CODE_ID = '1' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'śr.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'WEEKCODE' AND CODE_ID = '2' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'czw.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'WEEKCODE' AND CODE_ID = '3' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'pt.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'WEEKCODE' AND CODE_ID = '4' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'sob.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'WEEKCODE' AND CODE_ID = '5' AND LANG = 'pl';
UPDATE tbl_cmn_code_lang SET CODE_VALUE = 'niedz.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE CODE_TYPE = 'WEEKCODE' AND CODE_ID = '6' AND LANG = 'pl';
```
