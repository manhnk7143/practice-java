# Lô 6 — `tbl_dctnr_mgmt` — đọc tay phần còn lại (846 dòng → 692 UPDATE, 154 dòng đã đúng)

> **Trạng thái (16/09):** ✅ đã chạy trên `awx_portal` 16/09 (619 dòng; kiểm DB: dctnr `pl` đổi hôm nay = 55 + 881 + 619 = 1555, khớp) — nhớ bấm **Apply** ở màn Dictionary.
> **Đã chuyển 46 key header Excel sang lô 11** (16/09): `awx.admin.fwtype`, `com.152.connecttype`, `com.154.connectip`, `com.199.registerdate`, `com.204.servse`, `com.351.labeln`, `com.385.addc`, `com.386.addco`, `com.581.enddate`, `com.595.lastmoddate`, `com.663.propn`, `com.772.addcodethree`, `com.773.addcodefour`, `com.774.addcodefive`, `com.775.addcodesix`, `com.776.addcodeseven`, `com.849.platformCode`, `dlp.1017.envType`, `dlp.126.lblanlyenvcreateid`, `dlp.127.lblanlyenvcreatenm`, `dlp.22.anlyenvimgid`, `dlp.358.lblresgrpid`, `dlp.359.lblresgrpnm`, `dlp.378.lblusagedate`, `dlp.389.lblresenvid`, `dlp.390.lblresenvnm`, `dlp.394.lblaprvid`, `dlp.4.lblprojectcd`, `dlp.413.lblAprvMaxPhase`, `dlp.440.lblInferModelId`, `dlp.464.lblInferEnvId`, `dlp.467.lblInferModelNm`, `dlp.468.lblInferModelVer`, `dlp.497.lblInferEnvNm`, `dlp.5.lblprojectnm`, `dlp.527.lblInferEnvImgId`, `dlp.689.lblnodenm`, `dlp.71.lblprojectid`, `dlp.873.lblinfersvcid`, `dlp.project.projectstatus`, `gen.label.projectDesc`, `gen.label.projectId`, `gen.label.projectNm`, `mdm.229.dplRegDate`, `mdm.252.scheduleExeStts`, `spm.41.useTime`.

> **Đã loại 27 key** vì lô 7/8 (chạy 15/09) đã đặt giá trị mới hơn: `analysis.metering.delete.period`, `com.10.isuse`, `com.100.comcdtype`, `com.101.comcdvalue`, `com.102.comcdid`, `com.103.comcddesc`, `com.104.uppercomcdtype`, `com.105.uppercomcd`, `com.107.createdate`, `com.153.connectdate`, `com.200.viewcount`, `com.21.fnlmoddate`, `com.298.comcodv`, `com.480.execdate`, `com.695.mutitype`, `com.720.usageyn`, `com.846.popupPeriod`, `com.850.connectportal`, `dlp.1015.usage`, `dlp.1015.usageRate`, `dlp.186.lblquota`, `dlp.397.lblaprvtarget`, `dlp.398.lblaprvtask`, `dlp.400.lblaprvuseyn`, `dlp.720.lblinfersvcstatus`, `dlp.737.lbltrainnm`, `inference.metering.delete.period`. Không chạy lại lô này cho các key đó.
> **Đã chuyển 0 key sang lô 9** (các dòng `pl` = `en`), không còn trong lô này.

> Nguồn: tất cả dòng `pl` hợp lệ của `tbl_dctnr_mgmt` (có `ko` + `en`) không thuộc lô 5. SQL không bắt được vì `pl` đã có dấu Ba Lan và không lẫn từ nối tiếng Anh thông dụng, nhưng phần lớn là thay-từ giữ trật tự tiếng Anh (`Usługa Creation Błąd`, `Zestaw danych Wolumin Usuwanie Błąd`, `Projekt Nazwa`…) hoặc còn sót động từ tiếng Anh (`retrieving`, `downloading`, `succeeded`, `Sukcesfully`). Tôi đọc toàn bộ 846 dòng, đối chiếu `ko` (gốc) + `en`; dòng nào đúng thì giữ, sai thì sửa.
>
> Các nhóm đã sửa:
> - `alert.title.*` (~250 tiêu đề thông báo): đảo về trật tự Ba Lan, ví dụ `Usługa Creation Błąd` → `Tworzenie usługi nie powiodło się`, `Trenowanie Harmonogram Upgrade Ukończono` → `Aktualizacja harmonogramu trenowania zakończona`.
> - `alert.message.*` dạng `Żądany element ocena zadanie zakończył się…` → `Żądany Job oceny zakończył się nieprawidłowo.` (giữ "Job" như `ko`).
> - Nhãn cột Excel/màn hình (`awx.hub.observability.metering.excel.*`, `com.*`, `dlp.*`, `mdm.*`): `Projekt Nazwa` → `Nazwa projektu`, `Wspólne Kod Typ` → `Typ kodu ogólnego`, `Razem Tokens` → `Łącznie tokenów`.
> - Message lỗi `Wystąpił błąd podczas retrieving …` → `Wystąpił błąd podczas pobierania …`.
> - `Partia` (lô hàng) → `zadanie wsadowe` cho Batch; `Deweloperskie` đứng lẻ → `środowisko deweloperskie`.
> - `awx.hub.observability.externalai.access.err.invalidUseYn`: `en`/`pl` có `'Y'`/`'N'` (MessageFormat nuốt dấu nháy đơn) → bỏ dấu nháy.
> - Dòng giữ nguyên = các message đã dịch thật (`awx.hub.gallery.agent.err.*`, `alert.message.riskcenter.*`, `awx.admin.*`, `awx.builder.multimodal.*`…) và nhãn 1 từ đã đúng.
>
> Giữ nguyên placeholder `{n}`, `::`, `[Batch]`, dạng xuống dòng như `en`. Sau khi chạy script cần **Apply ở màn Dictionary** (hoặc restart nếu nhiều pod).

## Bảng đối chiếu (chỉ các dòng thay đổi)

| DCTNR_CODE | ko | en | pl hiện tại | **pl mới** |
|---|---|---|---|---|
| `alert.message.autoeval.complete.exception` | [{0}][{1}] 요청하신 평가 Job이 비정상 종료되었습니다. | [{0}][{1}] The requested evaluation job has terminated abnormally. | [{0}][{1}] Żądany element ocena zadanie zakończył się nieprawidłowo. | **[{0}][{1}] Żądany Job oceny zakończył się nieprawidłowo.** |
| `alert.message.autoeval.complete.fail` | [{0}][{1}] 요청하신 평가 Job이 비정상 종료되었습니다. | [{0}][{1}] The requested evaluation job has terminated abnormally. | [{0}][{1}] Żądany element ocena zadanie zakończył się nieprawidłowo. | **[{0}][{1}] Żądany Job oceny zakończył się nieprawidłowo.** |
| `alert.message.autoeval.complete.success` | [{0}][{1}] 요청하신 평가 Job이 완료되었습니다. | [{0}][{1}] The requested evaluation job has been completed. | [{0}][{1}] Żądany element ocena zadanie został zakończony. | **[{0}][{1}] Żądany Job oceny został zakończony.** |
| `alert.message.autoeval.start.success` | [{0}][{1}] 요청하신 평가 Job이 시작되었습니다. | [{0}][{1}] The requested evaluation job has started. | [{0}][{1}] Żądany element ocena zadanie został uruchomiony. | **[{0}][{1}] Żądany Job oceny został uruchomiony.** |
| `alert.message.batch.create.exception` | 스케줄 생성 배치 중 Exception 발생 :: {0} | An exception occurred during the schedule creation batch :: {0} | Wystąpił wyjątek podczas partii tworzenia harmonogramu :: {0} | **Wystąpił wyjątek podczas zadania wsadowego tworzenia harmonogramu :: {0}** |
| `alert.message.batch.run.exception.generate` | 알림메시지 생성 배치 실행 중 Exception 발생 :: {0} | An exception occurred while running the notification message creation batch :: {0} | Wystąpił wyjątek podczas uruchamiania partii tworzenia komunikatów powiadomień :: {0} | **Wystąpił wyjątek podczas zadania wsadowego tworzenia komunikatów powiadomień :: {0}** |
| `alert.message.batch.run.exception.jobstatusmonitor` | 스케줄 k8s 상태 모니터링 배치 실행 중 오류가 발생했습니다. ({0}) | An error occurred during the schedule K8s status monitoring batch. ({0}) | Wystąpił błąd podczas partii monitorowania statusu K8s harmonogramu. ({0}) | **Wystąpił błąd podczas zadania wsadowego monitorowania statusu K8s harmonogramu. ({0})** |
| `alert.message.batch.run.exception.mail` | 알림메시지 메일 발송 배치 실행 중 Exception 발생 :: {0} | An exception occurred while running the notification message mail sending batch :: {0} | Wystąpił wyjątek podczas uruchamiania partii wysyłki powiadomień e-mail :: {0} | **Wystąpił wyjątek podczas zadania wsadowego wysyłki powiadomień e-mail :: {0}** |
| `alert.message.batch.run.exception.schedulecleanup` | 스케줄 정리 배치 실행 중 오류가 발생했습니다. ({0}) | An error occurred during the schedule cleanup batch. ({0}) | Wystąpił błąd podczas partii czyszczenia harmonogramu. ({0}) | **Wystąpił błąd podczas zadania wsadowego czyszczenia harmonogramów. ({0})** |
| `alert.message.batch.run.exception.schedulecreate` | 스케줄 생성 배치 실행 중 오류가 발생했습니다. ({0}) | An error occurred during the schedule creation batch. ({0}) | Wystąpił błąd podczas partii tworzenia harmonogramu. ({0}) | **Wystąpił błąd podczas zadania wsadowego tworzenia harmonogramu. ({0})** |
| `alert.message.batch.run.exception.sms` | 알림메시지 SMS 발송 배치 실행 중 Exception 발생 :: {0} | An exception occurred while running the notification message SMS sending batch :: {0} | Wystąpił wyjątek podczas uruchamiania partii wysyłki powiadomień SMS :: {0} | **Wystąpił wyjątek podczas zadania wsadowego wysyłki powiadomień SMS :: {0}** |
| `alert.message.dataset.upload.exception.jobdir` | 학습 Job 결과 디렉토리를 복사하는 중 오류가 발생했습니다. ({0}) | An error occurred while copying the training job output directory. ({0}) | Wystąpił błąd podczas kopiowania katalogu wyników zadania treningowego. ({0}) | **Wystąpił błąd podczas kopiowania katalogu wyników Job trenowania. ({0})** |
| `alert.message.documentstore.delete.success.category` | [{0}] {1}⏎[{2}] {3} 및 하위 분류체계의 문서삭제가 완료되었습니다.⏎Total : {4} 건, 성공 : {5} 건, 실패 : {6} 건 | [{0}] {1}⏎Document deletion in [{2}] {3} and its subcategories has been completed.⏎Total: {4}, Success: {5}, Failed: {6} | [{0}] {1}⏎Usuwanie dokumentów w [{2}] {3} i jego podkategoriach zostało zakończone.⏎Razem: {4}, sukces: {5}, błąd: {6} | **[{0}] {1}⏎Usuwanie dokumentów w [{2}] {3} i jego podkategoriach zostało zakończone.⏎Razem: {4}, powodzenie: {5}, niepowodzenie: {6}** |
| `alert.message.dsextract.complete.exception` | [{0}][{1}] 요청하신 데이터셋 추출이 비정상 종료되었습니다. | [{0}][{1}] The requested dataset extraction has terminated abnormally. | [{0}][{1}] Żądany element zestaw danych extraction zakończył się nieprawidłowo. | **[{0}][{1}] Żądana ekstrakcja zbioru danych zakończyła się nieprawidłowo.** |
| `alert.message.dsextract.complete.success` | [{0}][{1}] 요청하신 데이터셋 추출이 완료되었습니다. | [{0}][{1}] The requested dataset extraction has been completed. | [{0}][{1}] Żądany element zestaw danych extraction został zakończony. | **[{0}][{1}] Żądana ekstrakcja zbioru danych została zakończona.** |
| `alert.message.dsssynthesis.complete.fail` | [{0}][{1}] 요청하신 합성 데이터셋 생성 Job이 비정상 종료되었습니다. | [{0}][{1}] The requested synthetic dataset generation job has terminated abnormally. | [{0}][{1}] Żądany element zadanie generowania syntetycznego zestawu danych zakończył się nieprawidłowo. | **[{0}][{1}] Żądany Job generowania syntetycznego zbioru danych zakończył się nieprawidłowo.** |
| `alert.message.dsssynthesis.complete.success` | [{0}][{1}] 요청하신 합성 데이터셋 생성 Job이 완료되었습니다. | [{0}][{1}] The requested synthetic dataset generation job has been completed. | [{0}][{1}] Żądany element zadanie generowania syntetycznego zestawu danych został zakończony. | **[{0}][{1}] Żądany Job generowania syntetycznego zbioru danych został zakończony.** |
| `alert.message.dsssynthesis.start.success` | [{0}][{1}] 요청하신 합성 데이터셋 생성 Job이 시작되었습니다. | [{0}][{1}] The requested synthetic dataset generation job has started. | [{0}][{1}] Żądany element zadanie generowania syntetycznego zestawu danych został uruchomiony. | **[{0}][{1}] Żądany Job generowania syntetycznego zbioru danych został uruchomiony.** |
| `alert.message.dsuploadfilter.complete.exception` | [{0}][{1}] 요청하신 데이터셋 업로드가 비정상 종료되었습니다. | [{0}][{1}] The requested dataset upload has terminated abnormally. | [{0}][{1}] Żądany element zestaw danych prześlij zakończył się nieprawidłowo. | **[{0}][{1}] Żądane przesyłanie zbioru danych zakończyło się nieprawidłowo.** |
| `alert.message.dsuploadfilter.complete.fail` | [{0}][{1}] 요청하신 데이터셋 업로드가 비정상 종료되었습니다. | [{0}][{1}] The requested dataset upload has terminated abnormally. | [{0}][{1}] Żądany element zestaw danych prześlij zakończył się nieprawidłowo. | **[{0}][{1}] Żądane przesyłanie zbioru danych zakończyło się nieprawidłowo.** |
| `alert.message.dsuploadfilter.complete.success` | [{0}][{1}] 요청하신 데이터셋 업로드가 완료되었습니다. | [{0}][{1}] The requested dataset upload has been completed. | [{0}][{1}] Żądany element zestaw danych prześlij został zakończony. | **[{0}][{1}] Żądane przesyłanie zbioru danych zostało zakończone.** |
| `alert.message.fdmodelreg.complete.exception` | [{0}][{1}] 요청하신 Foundation 모델 등록 Job이 비정상 종료되었습니다. | [{0}][{1}] The requested foundation model registration job has terminated abnormally. | [{0}][{1}] Żądany element zadanie rejestracji modelu Foundation zakończył się nieprawidłowo. | **[{0}][{1}] Żądany Job rejestracji modelu Foundation zakończył się nieprawidłowo.** |
| `alert.message.fdmodelreg.complete.fail` | [{0}][{1}] 요청하신 Foundation 모델 등록 Job이 비정상 종료되었습니다. | [{0}][{1}] The requested foundation model registration job has terminated abnormally. | [{0}][{1}] Żądany element zadanie rejestracji modelu Foundation zakończył się nieprawidłowo. | **[{0}][{1}] Żądany Job rejestracji modelu Foundation zakończył się nieprawidłowo.** |
| `alert.message.fdmodelreg.complete.success` | [{0}][{1}] 요청하신 Foundation 모델 등록 Job이 완료되었습니다. | [{0}][{1}] The requested foundation model registration job has been completed. | [{0}][{1}] Żądany element zadanie rejestracji modelu Foundation został zakończony. | **[{0}][{1}] Żądany Job rejestracji modelu Foundation został zakończony.** |
| `alert.message.fdmodelreg.start.success` | [{0}][{1}] 요청하신 Foundation 모델 등록 Job이 시작되었습니다. | [{0}][{1}] The requested foundation model registration job has started. | [{0}][{1}] Żądany element zadanie rejestracji modelu Foundation został uruchomiony. | **[{0}][{1}] Żądany Job rejestracji modelu Foundation został uruchomiony.** |
| `alert.message.ftmodelreg.complete.success` | [{0}][{1}] Fine-Tuned 모델{2} 확정이 완료되었습니다. | [{0}][{1}] Fine-tuned model{2} confirmation has been completed. | [{0}][{1}] model Fine-tuned{2} confirmation został zakończony. | **[{0}][{1}] Potwierdzenie modelu Fine-Tuned{2} zostało zakończone.** |
| `alert.message.humaneval.complete.success` | [{0}][{1}] 휴먼 평가가 완료되었습니다. | [{0}][{1}] Human evaluation has been completed | [{0}][{1}] Ocena ludzka został zakończony | **[{0}][{1}] Ocena Human została zakończona** |
| `alert.message.modeltrain.complete.exception` | [{0}][{1}] 요청하신 모델 학습 Job이 비정상 종료되었습니다. | [{0}][{1}] The requested model training job has terminated abnormally. | [{0}][{1}] Żądany element model zadanie treningowe zakończył się nieprawidłowo. | **[{0}][{1}] Żądany Job trenowania modelu zakończył się nieprawidłowo.** |
| `alert.message.modeltrain.complete.fail` | [{0}][{1}] 요청하신 모델 학습 Job이 비정상 종료되었습니다. | [{0}][{1}] The requested model training job has terminated abnormally. | [{0}][{1}] Żądany element model zadanie treningowe zakończył się nieprawidłowo. | **[{0}][{1}] Żądany Job trenowania modelu zakończył się nieprawidłowo.** |
| `alert.message.modeltrain.complete.success` | [{0}][{1}] 요청하신 모델 학습 Job이 완료되었습니다. | [{0}][{1}] The requested model training job has been completed. | [{0}][{1}] Żądany element model zadanie treningowe został zakończony. | **[{0}][{1}] Żądany Job trenowania modelu został zakończony.** |
| `alert.message.modeltrain.start.success` | [{0}][{1}] 요청하신 모델 학습 Job이 시작되었습니다. | [{0}][{1}] The requested model training job has started. | [{0}][{1}] Żądany element model zadanie treningowe został uruchomiony. | **[{0}][{1}] Żądany Job trenowania modelu został uruchomiony.** |
| `alert.message.project.create.exception` | 프로젝트 NAS Directory 생성 실패 :: {0} | Failed to create project NAS directory :: {0} | Nie udało się utwórz projekt katalog NAS :: {0} | **Nie udało się utworzyć katalogu NAS projektu :: {0}** |
| `alert.message.project.create.fail` | 프로젝트 k8s Object 생성 실패 :: {0} | Failed to create project k8s Object :: {0} | Nie udało się utwórz projekt k8s Obiekt :: {0} | **Nie udało się utworzyć obiektu k8s projektu :: {0}** |
| `alert.message.project.delete.fail` | 분석과제 삭제 실패 | Project Deletion Failed | Projekt Usuwanie Błąd | **Usunięcie projektu nie powiodło się** |
| `alert.message.resource.detect.alert` | [{0}] {1} / 프로젝트 : [{2}] {3} / 클러스터 : [{4}] {5} | [{0}] {1} / Project : [{2}] {3} / Cluster : [{4}] {5} | [{0}] {1} / Projekt : [{2}] {3} / Cluster : [{4}] {5} | **[{0}] {1} / Projekt : [{2}] {3} / Klaster : [{4}] {5}** |
| `alert.message.traindevatft.complete.success` | [{0}][{1}] Custom Tuning을 통한 모델{2} 등록이 완료되었습니다. | [{0}][{1}] Model{2} registration via Custom Tuning has been completed. | [{0}][{1}] Model{2} rejestracja via Custom Tuning został zakończony. | **[{0}][{1}] Rejestracja modelu{2} przez Custom Tuning została zakończona.** |
| `alert.message.training.batch.resource.delete.completed` | [Batch] k8s 클러스터 내 스케줄 관련 리소스가 모두 삭제되었습니다. | [Batch] All schedule-related K8S cluster resources were deleted. | [Partia] Wszystkie schedule-related K8S cluster zasoby were usunięto. | **[Batch] Wszystkie zasoby klastra K8S związane z harmonogramami zostały usunięte.** |
| `alert.message.training.candidate.select.completed` | 후보모델을 자동으로 선정하였습니다. | Candidate models were selected automatically. | Modele kandydujące were selected automatically. | **Modele kandydujące zostały wybrane automatycznie.** |
| `alert.message.training.candidate.select.failed` | 후보모델 선정에 실패하였습니다. | Failed to select candidate models. | Nie udało się wybierz modele kandydujące. | **Nie udało się wybrać modeli kandydujących.** |
| `alert.message.training.create.request.completed` | [04] 스케줄 생성 요청에 성공했습니다. | [04] Schedule creation request succeeded. | [04] Harmonogram creation żądanie succeeded. | **[04] Żądanie utworzenia harmonogramu powiodło się.** |
| `alert.message.training.create.request.failed` | [03] 스케줄 생성 요청에 실패했습니다. : {0} | [03] Schedule creation request failed: {0} | [03] Harmonogram creation żądanie niepowodzenie: {0} | **[03] Żądanie utworzenia harmonogramu nie powiodło się: {0}** |
| `alert.message.training.create.started` | 스케줄 생성을 시작합니다. | Schedule creation has started. | Harmonogram creation został uruchomiony. | **Rozpoczęto tworzenie harmonogramu.** |
| `alert.message.training.execute.failed` | [13] 스케줄 실행 중에 실패하였습니다. | [13] Schedule execution failed. | [13] Harmonogram wykonanie niepowodzenie. | **[13] Wykonanie harmonogramu nie powiodło się.** |
| `alert.message.training.job.execute.failed` | [13] Job 실행 중에 실패하였습니다. | [13] Job execution failed. | [13] Zadanie wykonanie niepowodzenie. | **[13] Wykonanie Job nie powiodło się.** |
| `alert.message.training.job.execute.failed.detail` | [13] Job 실행 중에 실패하였습니다. - {0} | [13] Job execution failed. - {0} | [13] Zadanie wykonanie niepowodzenie. - {0} | **[13] Wykonanie Job nie powiodło się. - {0}** |
| `alert.message.training.model.auto.upgrade.failed` | 모델 자동 업그레이드에 실패하였습니다. : {0} | Automatic model upgrade failed: {0} | Automatyczne model upgrade niepowodzenie: {0} | **Automatyczna aktualizacja modelu nie powiodła się: {0}** |
| `alert.message.training.resource.delete.failed` | 스케줄 관련 리소스 삭제에 실패했습니다. - {0} | Failed to delete schedule-related resources. - {0} | Nie udało się usuń schedule-related zasoby. - {0} | **Nie udało się usunąć zasobów związanych z harmonogramem. - {0}** |
| `alert.title.agent.share.success` | Agent 공유 성공 | Agent sharing success | Agent sharing sukces | **Udostępnienie Agent powiodło się** |
| `alert.title.agent.start.request` | Agent 시작 요청 | Agent Start Request | Agent Start Żądanie | **Żądanie uruchomienia Agent** |
| `alert.title.agent.stop.request` | Agent 정지 요청 | Agent Stop Request | Agent Stop Żądanie | **Żądanie zatrzymania Agent** |
| `alert.title.autoeval.complete.exception` | Auto Evaluation 오류 | Auto Evaluation 오류 | Automatyczne Ocena Błąd | **Błąd Auto Evaluation** |
| `alert.title.autoeval.complete.fail` | Auto Evaluation 실패 | Auto Evaluation Fail | Automatyczne Ocena Błąd | **Niepowodzenie Auto Evaluation** |
| `alert.title.autoeval.complete.success` | Auto Evaluation 성공 | Auto Evaluation Success | Automatyczne Ocena Sukces | **Powodzenie Auto Evaluation** |
| `alert.title.autoeval.start.success` | Auto Evaluation 시작 성공 | Auto Evaluation Start Success | Automatyczne Ocena Start Sukces | **Uruchomiono Auto Evaluation** |
| `alert.title.batch.run.exception.jobstatusmonitor` | 스케줄 상태 모니터링 배치 오류 | Schedule Status Monitoring Batch Error | Harmonogram Status Monitorowanie Partia Błąd | **Błąd zadania wsadowego monitorowania statusu harmonogramów** |
| `alert.title.batch.run.exception.schedulecleanup` | 스케줄 정리 배치 오류 | Schedule Cleanup Batch Error | Harmonogram Cleanup Partia Błąd | **Błąd zadania wsadowego czyszczenia harmonogramów** |
| `alert.title.batch.run.exception.schedulecreate` | 스케줄 생성 배치 오류 | Schedule Creation Batch Error | Harmonogram Creation Partia Błąd | **Błąd zadania wsadowego tworzenia harmonogramów** |
| `alert.title.dataset.copy.exception` | 데이터셋 복제 오류 | Dataset Duplication Error | Zestaw danych Duplikowanie Błąd | **Błąd duplikowania zbioru danych** |
| `alert.title.dataset.copy.exception.extnas` | 외부 NAS 데이터 복사 오류 | External NAS Data Copy Error | Zewnętrzne NAS Dane Kopiuj Błąd | **Błąd kopiowania danych z zewnętrznego NAS** |
| `alert.title.dataset.create.exception` | 데이터셋 볼륨 생성 오류 | Dataset Volume Creation Error | Zestaw danych Wolumin Creation Błąd | **Błąd tworzenia woluminu zbioru danych** |
| `alert.title.dataset.create.fail.k8svolume` | 데이터셋 볼륨 생성 실패 | Dataset Volume Creation Failed | Zestaw danych Wolumin Creation Błąd | **Tworzenie woluminu zbioru danych nie powiodło się** |
| `alert.title.dataset.create.fail.nasdir` | 데이터셋 NAS 디렉토리 생성 실패 | Dataset NAS Directory Creation Failed | Zestaw danych NAS Katalog Creation Błąd | **Tworzenie katalogu NAS zbioru danych nie powiodło się** |
| `alert.title.dataset.delete.exception` | 데이터셋 볼륨 삭제 오류 | Dataset Volume Deletion Error | Zestaw danych Wolumin Usuwanie Błąd | **Błąd usuwania woluminu zbioru danych** |
| `alert.title.dataset.delete.fail` | 데이터셋 볼륨 삭제 실패 | Dataset Volume Deletion Failed | Zestaw danych Wolumin Usuwanie Błąd | **Usuwanie woluminu zbioru danych nie powiodło się** |
| `alert.title.dataset.upload.exception.jobdir` | 학습 결과 복사 오류 | Training Output Copy Error | Trenowanie Wyjście Kopiuj Błąd | **Błąd kopiowania wyników trenowania** |
| `alert.title.dataset.upload.exception.localfile` | 데이터셋 파일 업로드 오류 | Dataset File Upload Error | Zestaw danych Plik Prześlij Błąd | **Błąd przesyłania pliku zbioru danych** |
| `alert.title.dataset.upload.exception.nasfile` | NAS 파일 복사 오류 | NAS File Copy Error | NAS Plik Kopiuj Błąd | **Błąd kopiowania plików NAS** |
| `alert.title.documentstore.collection.exception` | 문서수집 오류 | Document Collection Failed | Dokument Kolekcja Błąd | **Błąd zbierania dokumentów** |
| `alert.title.documentstore.delete.exception` | 문서삭제 실패 | Document Deletion Failed | Dokument Usuwanie Błąd | **Usuwanie dokumentów nie powiodło się** |
| `alert.title.documentstore.delete.exception.category` | 분류체계삭제 실패 | Category Deletion Failed | Kategoria Usuwanie Błąd | **Usuwanie kategorii nie powiodło się** |
| `alert.title.documentstore.delete.success` | 문서삭제 완료 | Document Deletion Completed | Dokument Usuwanie Ukończono | **Usuwanie dokumentów zakończone** |
| `alert.title.documentstore.delete.success.category` | 분류체계삭제 완료 | Category Deletion Completed | Kategoria Usuwanie Ukończono | **Usuwanie kategorii zakończone** |
| `alert.title.documentstore.download.alert` | 문서다운로드 결과 | Document Download Result | Dokument Pobierz Wynik | **Wynik pobierania dokumentów** |
| `alert.title.documentstore.download.exception` | 문서다운로드 실패 | Document Download Failed | Dokument Pobierz Błąd | **Pobieranie dokumentów nie powiodło się** |
| `alert.title.documentstore.download.success` | 문서다운로드 완료 | Document Download Completed | Dokument Pobierz Ukończono | **Pobieranie dokumentów zakończone** |
| `alert.title.dsextract.complete.exception` | 데이터셋 추출 오류 | Dataset Extraction Error | Zestaw danych Extraction Błąd | **Błąd ekstrakcji zbioru danych** |
| `alert.title.dsextract.complete.success` | 데이터셋 추출 완료 | Dataset Extraction Completed | Zestaw danych Extraction Ukończono | **Ekstrakcja zbioru danych zakończona** |
| `alert.title.dsssynthesis.complete.fail` | 합성 데이터셋 생성 실패 | Synthetic Dataset Generation Failed | Syntetyczny Zestaw danych Generowanie Błąd | **Generowanie syntetycznego zbioru danych nie powiodło się** |
| `alert.title.dsssynthesis.complete.success` | 합성 데이터셋 생성 완료 | Synthetic Dataset Generation Completed | Syntetyczny Zestaw danych Generowanie Ukończono | **Generowanie syntetycznego zbioru danych zakończone** |
| `alert.title.dsssynthesis.start.success` | 합성 데이터셋 생성 시작 | Synthetic Dataset Generation Started | Syntetyczny Zestaw danych Generowanie Uruchomiono | **Rozpoczęto generowanie syntetycznego zbioru danych** |
| `alert.title.dsuploadfilter.complete.exception` | 데이터셋 업로드 오류 | Dataset Upload Error | Zestaw danych Prześlij Błąd | **Błąd przesyłania zbioru danych** |
| `alert.title.dsuploadfilter.complete.fail` | 데이터셋 업로드 실패 | Dataset Upload Failed | Zestaw danych Prześlij Błąd | **Przesyłanie zbioru danych nie powiodło się** |
| `alert.title.dsuploadfilter.complete.success` | 데이터셋 업로드 완료 | Dataset Upload Completed | Zestaw danych Prześlij Ukończono | **Przesyłanie zbioru danych zakończone** |
| `alert.title.fdmodelreg.complete.exception` | Foundation 모델 등록 오류 | Foundation Model Registration Error | Foundation Model Rejestracja Błąd | **Błąd rejestracji modelu Foundation** |
| `alert.title.fdmodelreg.complete.fail` | Foundation 모델 등록 실패 | Foundation Model Registration Failed | Foundation Model Rejestracja Błąd | **Rejestracja modelu Foundation nie powiodła się** |
| `alert.title.fdmodelreg.complete.success` | Foundation 모델 등록 완료 | Foundation Model Registration Completed | Foundation Model Rejestracja Ukończono | **Rejestracja modelu Foundation zakończona** |
| `alert.title.fdmodelreg.duplication.exception` | Foundation 모델 복제 오류 | Foundation Model Duplication Error | Foundation Model Duplikowanie Błąd | **Błąd duplikowania modelu Foundation** |
| `alert.title.fdmodelreg.duplication.success` | Foundation 모델 복제 완료 | Foundation Model Duplication Completed | Foundation Model Duplikowanie Ukończono | **Duplikowanie modelu Foundation zakończone** |
| `alert.title.fdmodelreg.start.success` | Foundation 모델 등록 시작 | Foundation Model Registration Started | Foundation Model Rejestracja Uruchomiono | **Rozpoczęto rejestrację modelu Foundation** |
| `alert.title.ftmodelreg.complete.exception` | Fine-Tuned 모델 확정 오류 | Fine-Tuned Model Confirmation Error | Fine-Tuned Model Confirmation Błąd | **Błąd potwierdzenia modelu Fine-Tuned** |
| `alert.title.ftmodelreg.complete.fail` | Fine-Tuned 모델 확정 실패 | Fine-Tuned Model Confirmation Failed | Fine-Tuned Model Confirmation Błąd | **Potwierdzenie modelu Fine-Tuned nie powiodło się** |
| `alert.title.ftmodelreg.complete.success` | Fine-Tuned 모델 확정 완료 | Fine-Tuned Model Confirmation Completed | Fine-Tuned Model Confirmation Ukończono | **Potwierdzenie modelu Fine-Tuned zakończone** |
| `alert.title.ftmodelreg.duplication.exception` | Fine-Tuned 모델 복제 오류 | Fine-Tuned Model Duplication Error | Fine-Tuned Model Duplikowanie Błąd | **Błąd duplikowania modelu Fine-Tuned** |
| `alert.title.ftmodelreg.duplication.success` | Fine-Tuned 모델 복제 완료 | Fine-Tuned Model Duplication Completed | Fine-Tuned Model Duplikowanie Ukończono | **Duplikowanie modelu Fine-Tuned zakończone** |
| `alert.title.humaneval.complete.success` | Human 평가 완료 성공 | Human Evaluation Complete Success | Ludzka Ocena Zakończ Sukces | **Ocena Human zakończona pomyślnie** |
| `alert.title.humaneval.taskreg.success` | Human 평가자 등록 성공 | Human Evaluator Registration Success | Ludzka Evaluator Rejestracja Sukces | **Rejestracja oceniającego Human powiodła się** |
| `alert.title.modeltrain.complete.exception` | 학습 오류 | Training Error | Trenowanie Błąd | **Błąd trenowania** |
| `alert.title.modeltrain.complete.fail` | 학습 실패 | Training Failed | Trenowanie Błąd | **Trenowanie nie powiodło się** |
| `alert.title.modeltrain.complete.success` | 학습 완료 | Training Completed | Trenowanie Ukończono | **Trenowanie zakończone** |
| `alert.title.modeltrain.start.success` | 학습 시작 | Training Started | Trenowanie Uruchomiono | **Rozpoczęto trenowanie** |
| `alert.title.pipeline.download.alert` | 다운로드 결과 | Download Result | Pobierz Wynik | **Wynik pobierania** |
| `alert.title.pipeline.download.exception` | 다운로드 실패 | Download Failed | Pobierz Błąd | **Pobieranie nie powiodło się** |
| `alert.title.pipeline.download.exception.parsingchunking` | 파싱/청킹 다운로드 실패 | Download Parsing/Chunking Failed | Pobierz Parsing/Chunking Błąd | **Pobieranie parsowania/chunkingu nie powiodło się** |
| `alert.title.pipeline.download.success` | 다운로드 성공 | Download Successed | Pobierz Sukcesed | **Pobieranie powiodło się** |
| `alert.title.pipeline.download.success.parsingchunking` | 파싱/청킹 다운로드 성공 | Download Parsing/Chunking Successed | Pobierz Parsing/Chunking Sukcesed | **Pobieranie parsowania/chunkingu powiodło się** |
| `alert.title.pipeline.run.exception` | 파이프라인오류 | Pipeline Error | Pipeline Błąd | **Błąd pipeline** |
| `alert.title.pipeline.start.success` | 파이프라인시작 | Pipeline Started | Pipeline Uruchomiono | **Pipeline uruchomiony** |
| `alert.title.pipeline.stop.success` | 파이프라인중지 | Pipeline Stopped | Pipeline Zatrzymano | **Pipeline zatrzymany** |
| `alert.title.pipeline.terminate.success` | 파이프라인종료 | Pipeline Terminated | Pipeline Zakończono | **Pipeline zakończony** |
| `alert.title.project.update.success` | 노드 그룹 변경 | Change Node Group | Zmiana Węzeł Grupa | **Zmiana grupy węzłów** |
| `alert.title.prompt.share.success` | 프롬프트 공유 성공 | Prompt sharing success | Prompt sharing sukces | **Udostępnienie promptu powiodło się** |
| `alert.title.servicegateway.create.fail` | 서비스 생성 실패 | Service Creation Failed | Usługa Creation Błąd | **Tworzenie usługi nie powiodło się** |
| `alert.title.servicegateway.create.success` | 서비스 생성 성공 | Service Creation Success | Usługa Creation Sukces | **Tworzenie usługi powiodło się** |
| `alert.title.servicegateway.delete.fail` | 서비스 삭제 실패 | Service Deletion Failed | Usługa Usuwanie Błąd | **Usuwanie usługi nie powiodło się** |
| `alert.title.servicegateway.delete.success` | 서비스 삭제 성공 | Service Deletion Success | Usługa Usuwanie Sukces | **Usuwanie usługi powiodło się** |
| `alert.title.servicegateway.prodready.success` | 허브 등록 완료 | Hub registration complete | Hub rejestracja zakończ | **Rejestracja w Hub zakończona** |
| `alert.title.servicegateway.reset.fail` | 서비스 복구 실패 | Service Reset Failed | Usługa Reset Błąd | **Przywracanie usługi nie powiodło się** |
| `alert.title.servicegateway.reset.success` | 서비스 복구 성공 | Service Reset Success | Usługa Reset Sukces | **Przywracanie usługi powiodło się** |
| `alert.title.servicegateway.rollback.fail` | 롤백 실패 | Rollback Failed | Rollback Błąd | **Wycofanie nie powiodło się** |
| `alert.title.servicegateway.rollback.success` | 롤백 완료 | Rollback completed | Rollback ukończono | **Wycofanie zakończone** |
| `alert.title.servicegateway.start.fail` | 서비스 시작 실패 | Service Start Failed | Usługa Start Błąd | **Uruchomienie usługi nie powiodło się** |
| `alert.title.servicegateway.start.success` | 서비스 시작 성공 | Service Start Success | Usługa Start Sukces | **Uruchomienie usługi powiodło się** |
| `alert.title.servicegateway.stop.fail` | 서비스 정지 실패 | Service Stop Failed | Usługa Stop Błąd | **Zatrzymanie usługi nie powiodło się** |
| `alert.title.servicegateway.stop.success` | 서비스 정지 성공 | Service Stop Success | Usługa Stop Sukces | **Zatrzymanie usługi powiodło się** |
| `alert.title.servicegateway.update.fail` | 서비스 변경 실패 | Service Update Failed | Usługa Aktualizacja Błąd | **Zmiana usługi nie powiodła się** |
| `alert.title.servicegateway.update.success` | 서비스 변경 성공 | Service Update Success | Usługa Aktualizacja Sukces | **Zmiana usługi powiodła się** |
| `alert.title.servicegateway.upgrade.fail` | 업그레이드 실패 | Upgrade Failed | Upgrade Błąd | **Aktualizacja nie powiodła się** |
| `alert.title.servicegateway.upgrade.success` | 업그레이드 완료 | Upgrade complete | Upgrade zakończ | **Aktualizacja zakończona** |
| `alert.title.serving.create.fail` | 서비스 생성 실패 | Service Creation Failed | Usługa Creation Błąd | **Tworzenie usługi nie powiodło się** |
| `alert.title.serving.create.success` | 서비스 생성 성공 | Service Creation Success | Usługa Creation Sukces | **Tworzenie usługi powiodło się** |
| `alert.title.serving.delete.fail` | 서비스 삭제 실패 | Service Deletion Failed | Usługa Usuwanie Błąd | **Usuwanie usługi nie powiodło się** |
| `alert.title.serving.delete.success` | 서비스 삭제 성공 | Service Deletion Success | Usługa Usuwanie Sukces | **Usuwanie usługi powiodło się** |
| `alert.title.serving.prodready.success` | 허브 등록 완료 | Hub registration complete | Hub rejestracja zakończ | **Rejestracja w Hub zakończona** |
| `alert.title.serving.reset.fail` | 서비스 복구 실패 | Service Reset Failed | Usługa Reset Błąd | **Przywracanie usługi nie powiodło się** |
| `alert.title.serving.reset.success` | 서비스 복구 성공 | Service Reset Success | Usługa Reset Sukces | **Przywracanie usługi powiodło się** |
| `alert.title.serving.rollback.fail` | 롤백 실패 | Rollback Failed | Rollback Błąd | **Wycofanie nie powiodło się** |
| `alert.title.serving.rollback.success` | 롤백 완료 | Rollback completed | Rollback ukończono | **Wycofanie zakończone** |
| `alert.title.serving.start.fail` | 서비스 시작 실패 | Service Start Failed | Usługa Start Błąd | **Uruchomienie usługi nie powiodło się** |
| `alert.title.serving.start.success` | 서비스 시작 성공 | Service Start Success | Usługa Start Sukces | **Uruchomienie usługi powiodło się** |
| `alert.title.serving.stop.fail` | 서비스 정지 실패 | Service Stop Failed | Usługa Stop Błąd | **Zatrzymanie usługi nie powiodło się** |
| `alert.title.serving.stop.success` | 서비스 정지 성공 | Service Stop Success | Usługa Stop Sukces | **Zatrzymanie usługi powiodło się** |
| `alert.title.serving.update.fail` | 서비스 변경 실패 | Service Update Failed | Usługa Aktualizacja Błąd | **Zmiana usługi nie powiodła się** |
| `alert.title.serving.update.success` | 서비스 변경 성공 | Service Update Success | Usługa Aktualizacja Sukces | **Zmiana usługi powiodła się** |
| `alert.title.serving.upgrade.fail` | 업그레이드 실패 | Upgrade Failed | Upgrade Błąd | **Aktualizacja nie powiodła się** |
| `alert.title.serving.upgrade.success` | 업그레이드 완료 | Upgrade complete | Upgrade zakończ | **Aktualizacja zakończona** |
| `alert.title.servingstatus.change.alert` | 서비스 상태 변경 알림 | Service Status Change Alert | Usługa Status Zmiana Alert | **Powiadomienie o zmianie statusu usługi** |
| `alert.title.servingstatus.checkfail.alert` | 서비스 상태 조회 실패 | Service Status Check Failed | Usługa Status Check Błąd | **Sprawdzenie statusu usługi nie powiodło się** |
| `alert.title.stageserving.create.fail` | 서비스 생성 실패 | Service Creation Failed | Usługa Creation Błąd | **Tworzenie usługi nie powiodło się** |
| `alert.title.stageserving.create.success` | 서비스 생성 성공 | Service Creation Success | Usługa Creation Sukces | **Tworzenie usługi powiodło się** |
| `alert.title.stageserving.delete.fail` | 서비스 삭제 실패 | Service Deletion Failed | Usługa Usuwanie Błąd | **Usuwanie usługi nie powiodło się** |
| `alert.title.stageserving.delete.success` | 서비스 삭제 성공 | Service Deletion Success | Usługa Usuwanie Sukces | **Usuwanie usługi powiodło się** |
| `alert.title.stageserving.prodready.success` | 허브 등록 완료 | Hub registration complete | Hub rejestracja zakończ | **Rejestracja w Hub zakończona** |
| `alert.title.stageserving.reset.fail` | 서비스 복구 실패 | Service Reset Failed | Usługa Reset Błąd | **Przywracanie usługi nie powiodło się** |
| `alert.title.stageserving.reset.success` | 서비스 복구 성공 | Service Reset Success | Usługa Reset Sukces | **Przywracanie usługi powiodło się** |
| `alert.title.stageserving.rollback.fail` | 롤백 실패 | Rollback Failed | Rollback Błąd | **Wycofanie nie powiodło się** |
| `alert.title.stageserving.rollback.success` | 롤백 완료 | Rollback completed | Rollback ukończono | **Wycofanie zakończone** |
| `alert.title.stageserving.start.fail` | 서비스 시작 실패 | Service Start Failed | Usługa Start Błąd | **Uruchomienie usługi nie powiodło się** |
| `alert.title.stageserving.start.success` | 서비스 시작 성공 | Service Start Success | Usługa Start Sukces | **Uruchomienie usługi powiodło się** |
| `alert.title.stageserving.stop.fail` | 서비스 정지 실패 | Service Stop Failed | Usługa Stop Błąd | **Zatrzymanie usługi nie powiodło się** |
| `alert.title.stageserving.stop.success` | 서비스 정지 성공 | Service Stop Success | Usługa Stop Sukces | **Zatrzymanie usługi powiodło się** |
| `alert.title.stageserving.update.fail` | 서비스 변경 실패 | Service Update Failed | Usługa Aktualizacja Błąd | **Zmiana usługi nie powiodła się** |
| `alert.title.stageserving.update.success` | 서비스 변경 성공 | Service Update Success | Usługa Aktualizacja Sukces | **Zmiana usługi powiodła się** |
| `alert.title.stageserving.upgrade.fail` | 업그레이드 실패 | Upgrade Failed | Upgrade Błąd | **Aktualizacja nie powiodła się** |
| `alert.title.stageserving.upgrade.success` | 업그레이드 완료 | Upgrade complete | Upgrade zakończ | **Aktualizacja zakończona** |
| `alert.title.testserving.create.fail` | 서비스 생성 실패 | Service Creation Failed | Usługa Creation Błąd | **Tworzenie usługi nie powiodło się** |
| `alert.title.testserving.create.success` | 서비스 생성 성공 | Service Creation Success | Usługa Creation Sukces | **Tworzenie usługi powiodło się** |
| `alert.title.testserving.delete.fail` | 서비스 삭제 실패 | Service Deletion Failed | Usługa Usuwanie Błąd | **Usuwanie usługi nie powiodło się** |
| `alert.title.testserving.delete.success` | 서비스 삭제 성공 | Service Deletion Success | Usługa Usuwanie Sukces | **Usuwanie usługi powiodło się** |
| `alert.title.testserving.prodready.success` | 허브 등록 완료 | Hub registration complete | Hub rejestracja zakończ | **Rejestracja w Hub zakończona** |
| `alert.title.testserving.reset.fail` | 서비스 복구 실패 | Service Reset Failed | Usługa Reset Błąd | **Przywracanie usługi nie powiodło się** |
| `alert.title.testserving.reset.success` | 서비스 복구 성공 | Service Reset Success | Usługa Reset Sukces | **Przywracanie usługi powiodło się** |
| `alert.title.testserving.rollback.fail` | 롤백 실패 | Rollback Failed | Rollback Błąd | **Wycofanie nie powiodło się** |
| `alert.title.testserving.rollback.success` | 롤백 완료 | Rollback completed | Rollback ukończono | **Wycofanie zakończone** |
| `alert.title.testserving.start.fail` | 서비스 시작 실패 | Service Start Failed | Usługa Start Błąd | **Uruchomienie usługi nie powiodło się** |
| `alert.title.testserving.start.success` | 서비스 시작 성공 | Service Start Success | Usługa Start Sukces | **Uruchomienie usługi powiodło się** |
| `alert.title.testserving.stop.fail` | 서비스 정지 실패 | Service Stop Failed | Usługa Stop Błąd | **Zatrzymanie usługi nie powiodło się** |
| `alert.title.testserving.stop.success` | 서비스 정지 성공 | Service Stop Success | Usługa Stop Sukces | **Zatrzymanie usługi powiodło się** |
| `alert.title.testserving.update.fail` | 서비스 변경 실패 | Service Update Failed | Usługa Aktualizacja Błąd | **Zmiana usługi nie powiodła się** |
| `alert.title.testserving.update.success` | 서비스 변경 성공 | Service Update Success | Usługa Aktualizacja Sukces | **Zmiana usługi powiodła się** |
| `alert.title.testserving.upgrade.fail` | 업그레이드 실패 | Upgrade Failed | Upgrade Błąd | **Aktualizacja nie powiodła się** |
| `alert.title.testserving.upgrade.success` | 업그레이드 완료 | Upgrade complete | Upgrade zakończ | **Aktualizacja zakończona** |
| `alert.title.traindevatft.complete.exception` | Custom Lab 모델 등록 오류 | Custom Lab Model Registration Error | Custom Lab Model Rejestracja Błąd | **Błąd rejestracji modelu Custom Lab** |
| `alert.title.traindevatft.complete.fail` | Custom Lab 모델 등록 실패 | Custom Lab Model Registration Failed | Custom Lab Model Rejestracja Błąd | **Rejestracja modelu Custom Lab nie powiodła się** |
| `alert.title.traindevatft.complete.success` | Custom Lab 모델 등록 완료 | Custom Lab Model Registration Completed | Custom Lab Model Rejestracja Ukończono | **Rejestracja modelu Custom Lab zakończona** |
| `alert.title.traindevenv.create.fail` | Custom Lab 환경 생성 실패 | Custom Lab Environment Creation Failed | Custom Lab Środowisko Creation Błąd | **Tworzenie środowiska Custom Lab nie powiodło się** |
| `alert.title.traindevenv.create.success` | Custom Lab 환경 생성 성공 | Custom Lab Environment Creation Success | Custom Lab Środowisko Creation Sukces | **Tworzenie środowiska Custom Lab powiodło się** |
| `alert.title.traindevenv.delete.fail` | Custom Lab 환경 삭제 실패 | Custom Lab Environment Deletion Failed | Custom Lab Środowisko Usuwanie Błąd | **Usuwanie środowiska Custom Lab nie powiodło się** |
| `alert.title.traindevenv.delete.success` | Custom Lab 환경 삭제 성공 | Custom Lab Environment Deletion Success | Custom Lab Środowisko Usuwanie Sukces | **Usuwanie środowiska Custom Lab powiodło się** |
| `alert.title.traindevenv.force_stop.fail` | Custom Lab 환경 강제 정지 실패 | Custom Lab Environment Force Stop Failed | Custom Lab Środowisko Force Stop Błąd | **Wymuszone zatrzymanie środowiska Custom Lab nie powiodło się** |
| `alert.title.traindevenv.force_stop.success` | Custom Lab 환경 강제 정지 성공 | Custom Lab Environment Force Stop Success | Custom Lab Środowisko Force Stop Sukces | **Wymuszone zatrzymanie środowiska Custom Lab powiodło się** |
| `alert.title.traindevenv.reset.fail` | Custom Lab 환경 재시작 실패 | Custom Lab Environment Reset Failed | Custom Lab Środowisko Reset Błąd | **Ponowne uruchomienie środowiska Custom Lab nie powiodło się** |
| `alert.title.traindevenv.reset.success` | Custom Lab 환경 재시작 성공 | Custom Lab Environment Reset Success | Custom Lab Środowisko Reset Sukces | **Ponowne uruchomienie środowiska Custom Lab powiodło się** |
| `alert.title.traindevenv.save.fail` | Custom Lab 환경 저장 실패 | Custom Lab Environment Save Failed | Custom Lab Środowisko Zapisz Błąd | **Zapisanie środowiska Custom Lab nie powiodło się** |
| `alert.title.traindevenv.save.success` | Custom Lab 환경 저장 성공 | Custom Lab Environment Save Success | Custom Lab Środowisko Zapisz Sukces | **Zapisanie środowiska Custom Lab powiodło się** |
| `alert.title.traindevenv.start.fail` | Custom Lab 환경 시작 실패 | Custom Lab Environment Start Failed | Custom Lab Środowisko Start Błąd | **Uruchomienie środowiska Custom Lab nie powiodło się** |
| `alert.title.traindevenv.start.success` | Custom Lab 환경 시작 성공 | Custom Lab Environment Start Success | Custom Lab Środowisko Start Sukces | **Uruchomienie środowiska Custom Lab powiodło się** |
| `alert.title.traindevenv.stop.fail` | Custom Lab 환경 정지 실패 | Custom Lab Environment Stop Failed | Custom Lab Środowisko Stop Błąd | **Zatrzymanie środowiska Custom Lab nie powiodło się** |
| `alert.title.traindevenv.stop.success` | Custom Lab 환경 정지 성공 | Custom Lab Environment Stop Success | Custom Lab Środowisko Stop Sukces | **Zatrzymanie środowiska Custom Lab powiodło się** |
| `alert.title.traindevenv.update.fail` | Custom Lab 환경 변경 실패 | Custom Lab Environment Update Failed | Custom Lab Środowisko Aktualizacja Błąd | **Zmiana środowiska Custom Lab nie powiodła się** |
| `alert.title.traindevenv.update.success` | Custom Lab 환경 변경 성공 | Custom Lab Environment Update Success | Custom Lab Środowisko Aktualizacja Sukces | **Zmiana środowiska Custom Lab powiodła się** |
| `alert.title.training.create.exception` | 학습 스케줄 생성 오류 | Training Schedule Creation Error | Trenowanie Harmonogram Creation Błąd | **Błąd tworzenia harmonogramu trenowania** |
| `alert.title.training.create.fail` | 학습 스케줄 생성 실패 | Training Schedule Creation Failed | Trenowanie Harmonogram Creation Błąd | **Tworzenie harmonogramu trenowania nie powiodło się** |
| `alert.title.training.create.success` | 학습 스케줄 생성 완료 | Training Schedule Creation Completed | Trenowanie Harmonogram Creation Ukończono | **Tworzenie harmonogramu trenowania zakończone** |
| `alert.title.training.delete.exception.schedule` | 학습 스케줄 삭제 오류 | Training Schedule Deletion Error | Trenowanie Harmonogram Usuwanie Błąd | **Błąd usuwania harmonogramu trenowania** |
| `alert.title.training.delete.fail.schedule` | 학습 스케줄 삭제 실패 | Training Schedule Deletion Failed | Trenowanie Harmonogram Usuwanie Błąd | **Usuwanie harmonogramu trenowania nie powiodło się** |
| `alert.title.training.delete.success` | 학습 삭제 완료 | Training Deletion Completed | Trenowanie Usuwanie Ukończono | **Usuwanie trenowania zakończone** |
| `alert.title.training.delete.success.schedule` | 학습 스케줄 삭제 완료 | Training Schedule Deletion Completed | Trenowanie Harmonogram Usuwanie Ukończono | **Usuwanie harmonogramu trenowania zakończone** |
| `alert.title.training.insert.success` | 학습 등록 완료 | Training Registration Completed | Trenowanie Rejestracja Ukończono | **Rejestracja trenowania zakończona** |
| `alert.title.training.run.alert.saveresult` | 스케줄 실행 실패 | Schedule Execution Failed | Harmonogram Wykonanie Błąd | **Wykonanie harmonogramu nie powiodło się** |
| `alert.title.training.run.fail.jobstatus` | 스케줄 실행 실패 | Schedule Execution Failed | Harmonogram Wykonanie Błąd | **Wykonanie harmonogramu nie powiodło się** |
| `alert.title.training.run.success.jobstatus` | 스케줄 실행 완료 | Schedule Execution Completed | Harmonogram Wykonanie Ukończono | **Wykonanie harmonogramu zakończone** |
| `alert.title.training.run.success.saveresult` | 스케줄 실행 완료 | Schedule Execution Completed | Harmonogram Wykonanie Ukończono | **Wykonanie harmonogramu zakończone** |
| `alert.title.training.stop.exception` | 학습 스케줄 중지 오류 | Training Schedule Stop Error | Trenowanie Harmonogram Stop Błąd | **Błąd zatrzymania harmonogramu trenowania** |
| `alert.title.training.stop.fail` | 학습 스케줄 중지 실패 | Training Schedule Stop Failed | Trenowanie Harmonogram Stop Błąd | **Zatrzymanie harmonogramu trenowania nie powiodło się** |
| `alert.title.training.stop.success` | 학습 스케줄 중지 완료 | Training Schedule Stop Completed | Trenowanie Harmonogram Stop Ukończono | **Zatrzymanie harmonogramu trenowania zakończone** |
| `alert.title.training.update.success` | 학습 수정 완료 | Training Update Completed | Trenowanie Aktualizacja Ukończono | **Modyfikacja trenowania zakończona** |
| `alert.title.training.upgrade.exception` | 학습 스케줄 업그레이드 오류 | Training Schedule Upgrade Error | Trenowanie Harmonogram Upgrade Błąd | **Błąd aktualizacji harmonogramu trenowania** |
| `alert.title.training.upgrade.fail` | 학습 스케줄 업그레이드 실패 | Training Schedule Upgrade Failed | Trenowanie Harmonogram Upgrade Błąd | **Aktualizacja harmonogramu trenowania nie powiodła się** |
| `alert.title.training.upgrade.success` | 학습 스케줄 업그레이드 완료 | Training Schedule Upgrade Completed | Trenowanie Harmonogram Upgrade Ukończono | **Aktualizacja harmonogramu trenowania zakończona** |
| `analysis.environment.nodeselector.invalid` | 개발환경 노드 셀렉터가 올바르지 않습니다. | Invalid Development node selector. | Invalid Deweloperskie węzeł selector. | **Nieprawidłowy selektor węzła środowiska deweloperskiego.** |
| `analysis.search.ownerwithmemcnt` | 소유자(멤버수) | Owner(Member Cnt.) | Właściciel(Member Cnt.) | **Właściciel (liczba członków)** |
| `anl.242.catNm` | 카테고리명 | Category Name | Kategoria Nazwa | **Nazwa kategorii** |
| `anl.70.pubstat` | 전체공개여부 | Public YN | Publiczne YN | **Publiczny (Y/N)** |
| `awx.admin.dateNotInPast` | {0}는 과거일 수 없습니다 | {0} cannot be in the past | {0} nie jest datą z przeszłości | **{0} nie może być datą z przeszłości** |
| `awx.admin.failReadGatewayConfig` | 게이트웨이 구성 읽기에 실패했습니다. | Failed to read gateway configuration. | Nie udało się odczyt brama konfiguracja. | **Nie udało się odczytać konfiguracji bramy.** |
| `awx.admin.maxlengthfieldmenunm` | 이름의 길이는 64자를 초과할 수 없습니다. | Menu name must not exceed 64 characters. | Długość nie może przekraczać 64 znaków. | **Długość nazwy nie może przekraczać 64 znaków.** |
| `awx.admin.maxuploadsizeexceeded` | 업로드 가능한 최대 파일 용량을 초과했습니다. | Maximum upload size exceeded. | Maksymalna prześlij rozmiar exceeded. | **Przekroczono maksymalny rozmiar przesyłanego pliku.** |
| `awx.admin.nodelabelprefixinvalid` | 라벨키는 [awx.]으로 시작해야 합니다. | Label Key must start with [awx.] | Etykieta Key must start z [awx.] | **Klucz etykiety musi zaczynać się od [awx.]** |
| `awx.artifact.label.artifactimage` | 아티팩트 이미지 | Artifact Image | Artefakt Obraz | **Obraz artefaktu** |
| `awx.artifact.update.fail.copyfile.async` | 모델 파일 비동기 복사에 실패하였습니다. | Async Copy files from Models failed. | Async Kopiuj pliki z Models niepowodzenie. | **Asynchroniczne kopiowanie plików modelu nie powiodło się.** |
| `awx.artifact.update.fail.copyfile.sync` | 모델 파일 복사에 실패하였습니다. | Copy files from Models failed. | Kopiuj pliki z Models niepowodzenie. | **Kopiowanie plików modelu nie powiodło się.** |
| `awx.artifact.update.fail.db` | 아티팩트 DB 수정에 실패하였습니다. | Artifact DB update failed. | Artefakt DB aktualizacja niepowodzenie. | **Aktualizacja artefaktu w DB nie powiodła się.** |
| `awx.artifact.update.fail.dir` | 아티팩트 디렉토리 생성에 실패하였습니다. | Artifact Directory creation failed. | Artefakt Katalog creation niepowodzenie. | **Tworzenie katalogu artefaktu nie powiodło się.** |
| `awx.builder.analysis.environment.create.call.failed` | 분석환경 생성 호출에 실패하였습니다.([{0}]) | Analysis environment creation call failed.([{0}]) | Środowisko analityczne creation wywołanie niepowodzenie.([{0}]) | **Żądanie utworzenia środowiska analitycznego nie powiodło się.([{0}])** |
| `awx.builder.analysis.environment.create.call.succeeded` | 분석환경 생성 호출에 성공하였습니다. | Analysis environment creation call succeeded. | Środowisko analityczne creation wywołanie succeeded. | **Żądanie utworzenia środowiska analitycznego powiodło się.** |
| `awx.builder.analysis.environment.create.folder.failed` | 폴더 생성에 실패하였습니다. | Folder creation failed. | Folder creation niepowodzenie. | **Tworzenie folderu nie powiodło się.** |
| `awx.builder.analysis.environment.delete.batch.call.failed` | 분석환경 삭제 호출에 실패하였습니다.([{0}]) | Analysis environment deletion call failed.([{0}]) | Środowisko analityczne usuwanie wywołanie niepowodzenie.([{0}]) | **Żądanie usunięcia środowiska analitycznego nie powiodło się.([{0}])** |
| `awx.builder.analysis.environment.delete.call.failed` | 분석환경 삭제 호출에 실패하였습니다.([{0}]) | Analysis environment deletion call failed.([{0}]) | Środowisko analityczne usuwanie wywołanie niepowodzenie.([{0}]) | **Żądanie usunięcia środowiska analitycznego nie powiodło się.([{0}])** |
| `awx.builder.analysis.environment.delete.call.succeeded` | 분석환경 삭제 호출에 성공하였습니다. | Analysis environment deletion call succeeded. | Środowisko analityczne usuwanie wywołanie succeeded. | **Żądanie usunięcia środowiska analitycznego powiodło się.** |
| `awx.builder.analysis.environment.image.changed` | 분석환경 이미지가 변경되었습니다.([{0}]) | Analysis environment image has been changed.([{0}]) | Środowisko analityczne obraz został zmieniony.([{0}]) | **Obraz środowiska analitycznego został zmieniony.([{0}])** |
| `awx.builder.analysis.environment.reserve.schedule.changed` | 분석환경 예약 스케줄이 변경되었습니다. | Analysis environment reservation schedule has been changed. | Środowisko analityczne rezerwacja harmonogram został zmieniony. | **Harmonogram rezerwacji środowiska analitycznego został zmieniony.** |
| `awx.builder.analysis.environment.security.delete.failed.simple` | Security Group Rule 삭제에 실패했습니다. | Failed to delete Security Group Rule. | Nie udało się usuń Security Grupa Rule. | **Nie udało się usunąć Security Group Rule.** |
| `awx.builder.analysis.environment.start.call.failed` | 분석환경 시작 호출에 실패하였습니다.([{0}]) | Analysis environment start call failed.([{0}]) | Środowisko analityczne start wywołanie niepowodzenie.([{0}]) | **Żądanie uruchomienia środowiska analitycznego nie powiodło się.([{0}])** |
| `awx.builder.analysis.environment.start.call.succeeded` | 분석환경 시작 호출에 성공하였습니다.([{0}]) | Analysis environment start call succeeded.([{0}]) | Środowisko analityczne start wywołanie succeeded.([{0}]) | **Żądanie uruchomienia środowiska analitycznego powiodło się.([{0}])** |
| `awx.builder.analysis.environment.start.resource.update.failed` | Quota, Dataset, Volume 업데이트에 실패하였습니다. [{0}] | Quota, dataset, and volume update failed. [{0}] | Quota, zestaw danych, i wolumin aktualizacja niepowodzenie. [{0}] | **Aktualizacja Quota, zbioru danych i woluminu nie powiodła się. [{0}]** |
| `awx.builder.analysis.environment.start.route.refresh.failed` | 접속 경로 현행화에 실패하였습니다. [{0}] | Connection route refresh failed. [{0}] | Połączenie route refresh niepowodzenie. [{0}] | **Odświeżenie ścieżki dostępu nie powiodło się. [{0}]** |
| `awx.builder.analysis.environment.stop.call.failed` | 분석환경 정지 호출에 실패하였습니다.([{0}]) | Analysis environment stop call failed.([{0}]) | Środowisko analityczne stop wywołanie niepowodzenie.([{0}]) | **Żądanie zatrzymania środowiska analitycznego nie powiodło się.([{0}])** |
| `awx.builder.analysis.environment.stop.call.succeeded` | 분석환경 정지 호출에 성공하였습니다. | Analysis environment stop call succeeded. | Środowisko analityczne stop wywołanie succeeded. | **Żądanie zatrzymania środowiska analitycznego powiodło się.** |
| `awx.builder.metering.daily.stats.download.error` | 미터링 일별 통계 다운로드 중 오류가 발생했습니다. | An error occurred while downloading daily metering statistics. | Wystąpił błąd podczas downloading daily pomiar statistics. | **Wystąpił błąd podczas pobierania dziennych statystyk pomiaru.** |
| `awx.builder.metering.stats.download.error` | 미터링 통계 다운로드 중 오류가 발생했습니다. | An error occurred while downloading metering statistics. | Wystąpił błąd podczas downloading pomiar statistics. | **Wystąpił błąd podczas pobierania statystyk pomiaru.** |
| `awx.foundation.dataset.copy.completed` | 복사 완료되었습니다. | Copy completed. | Kopiuj ukończono. | **Kopiowanie zakończone.** |
| `awx.foundation.dataset.copy.failed` | 복사에 실패하였습니다. ({0}) | Copy failed. ({0}) | Kopiuj niepowodzenie. ({0}) | **Kopiowanie nie powiodło się. ({0})** |
| `awx.foundation.dataset.copy.requested` | 복사 요청에 성공하였습니다. | Copy request succeeded. | Kopiuj żądanie succeeded. | **Żądanie kopiowania powiodło się.** |
| `awx.foundation.dataset.snapshot.copy.requested` | 스냅샷 생성 요청에 성공하였습니다. | Snapshot creation request succeeded. | Snapshot creation żądanie succeeded. | **Żądanie utworzenia snapshotu powiodło się.** |
| `awx.foundation.dataset.upload.file.delete.failed` | 삭제 실패: {0} | Deletion failed: {0} | Usuwanie niepowodzenie: {0} | **Usuwanie nie powiodło się: {0}** |
| `awx.foundation.file.copy.completed` | 복사 완료되었습니다. | Copy completed. | Kopiuj ukończono. | **Kopiowanie zakończone.** |
| `awx.foundation.file.copy.failed` | 복사에 실패하였습니다. ({0}) ({1}) | Copy failed. ({0}) ({1}) | Kopiuj niepowodzenie. ({0}) ({1}) | **Kopiowanie nie powiodło się. ({0}) ({1})** |
| `awx.foundation.file.copy.requested` | 복사 요청에 성공하였습니다. | Copy request succeeded. | Kopiuj żądanie succeeded. | **Żądanie kopiowania powiodło się.** |
| `awx.foundation.imgsave.complete` | 현재 이미지 저장을 완료했습니다. | Current image saved successfully. | Current obraz saved pomyślnie. | **Bieżący obraz został zapisany.** |
| `awx.foundation.imgsave.custom.complete` | 커스텀 이미지({0}) 저장을 완료했습니다. | Custom image ({0}) saved successfully. | Custom obraz ({0}) saved pomyślnie. | **Obraz niestandardowy ({0}) został zapisany.** |
| `awx.foundation.imgsave.err.auth` | 레지스트리 인증에 실패했습니다. | Registry authentication failed. | Registry uwierzytelnianie niepowodzenie. | **Uwierzytelnianie w rejestrze nie powiodło się.** |
| `awx.hub.agentgateway.error.configMap.sync` | ConfigMap 동기화 중 오류가 발생하였습니다. | An error occurred during ConfigMap synchronization. | Wystąpił błąd podczas ConfigMap synchronization. | **Wystąpił błąd podczas synchronizacji ConfigMap.** |
| `awx.hub.agentgateway.error.vmcp.undeletable` | 활성상태의 vMCP는 삭제할 수 없습니다. | Active vMCPs cannot be deleted. | Aktywne vMCPs nie może być usunięto. | **Nie można usunąć aktywnego vMCP.** |
| `awx.hub.cfgmap.serialize.err` | ConfigMap 데이터 직렬화 실패 | Failed to serialize ConfigMap data. | Nie udało się serialize ConfigMap dane. | **Nie udało się zserializować danych ConfigMap.** |
| `awx.hub.endpoint.error.006` | Studio API에서 리소스 목록을 가져오는 데 실패했습니다. | Failed to retrieve resource list from Studio API. | Nie udało się retrieve zasób lista z Studio API. | **Nie udało się pobrać listy zasobów ze Studio API.** |
| `awx.hub.endpoint.error.007` | Studio API에서 리소스 세부 정보를 가져오는 데 실패했습니다. | Failed to retrieve resource detail from Studio API. | Nie udało się retrieve zasób szczegóły z Studio API. | **Nie udało się pobrać szczegółów zasobu ze Studio API.** |
| `awx.hub.endpoint.error.011` | LLM 모델 정보 복호화에 실패했습니다. | Failed to decode LLM model information. | Nie udało się decode LLM model informacje. | **Nie udało się odszyfrować informacji o modelu LLM.** |
| `awx.hub.endpoint.error.012` | LLM 모델 정보가 없습니다. | There is no LLM model information. | Nie ma LLM model informacje. | **Brak informacji o modelu LLM.** |
| `awx.hub.endpoint.error.015` | 지원하지 않는 유형코드입니다. | Unsupported type code. | Unsupported typ kod. | **Nieobsługiwany kod typu.** |
| `awx.hub.endpoint.error.019` | LLM 서비스 엔드포인트 생성에 실패했습니다. | Failed to create LLM service endpoint. | Nie udało się utwórz LLM usługa endpoint. | **Nie udało się utworzyć endpointu usługi LLM.** |
| `awx.hub.extapi.service.error.deploy` | 해당 서비스는 배포 가능한 상태가 아닙니다. | The service is not in a deployable state. | Usługa nie jest dostępna do wdrożenia. | **Usługa nie jest w stanie umożliwiającym wdrożenie.** |
| `awx.hub.extapi.service.error.forcestop` | 해당 서비스는 강제정지 가능한 상태가 아닙니다. | The service is not in a state that can be forcibly suspended. | Usługa nie znajduje się w stanie umożliwiającym jej zatrzymanie siłą. | **Usługa nie jest w stanie umożliwiającym wymuszone zatrzymanie.** |
| `awx.hub.extapi.service.error.notfound` | 요청하신 서비스가 HUB에 존재하지 않습니다. | The requested service does not exist in the HUB. | Żądana usługa nie istnieje w HUB-ie. | **Żądana usługa nie istnieje w HUB.** |
| `awx.hub.extapi.service.error.reset` | 해당 서비스는 복구 가능한 상태가 아닙니다. | The service is not in a recoverable state. | Usługa nie jest w stanie umożliwiającym odzyskanie. | **Usługa nie jest w stanie umożliwiającym przywrócenie.** |
| `awx.hub.extapi.service.error.start` | 해당 서비스는 시작 가능한 상태가 아닙니다. | The service is not in a ready-to-start state. | Usługa nie jest w stanie umożliwiającym jej uruchomienie. | **Usługa nie jest w stanie umożliwiającym uruchomienie.** |
| `awx.hub.extapi.service.error.stop` | 해당 서비스는 정지 가능한 상태가 아닙니다. | The service is not in a state that can be suspended. | Usługa nie znajduje się w stanie umożliwiającym jej zawieszenie. | **Usługa nie jest w stanie umożliwiającym zatrzymanie.** |
| `awx.hub.gallery.excel.agent.desc` | Agent설명 | Agent description | Agent opis | **Opis Agent** |
| `awx.hub.gallery.excel.agent.name` | Agent명 | Agent name | Agent nazwa | **Nazwa Agent** |
| `awx.hub.gallery.excel.agent.type` | Agent 유형 | Agent type | Agent typ | **Typ Agent** |
| `awx.hub.gallery.excel.agent.ver` | Agent버전 | Agent version | Agent wersja | **Wersja Agent** |
| `awx.hub.gallery.excel.common.approvalStatus` | 승인상태 | Approval status | Zatwierdzenie status | **Status zatwierdzenia** |
| `awx.hub.gallery.excel.common.public` | 공개 범위 | Access Scope | Dostęp Scope | **Zakres dostępu** |
| `awx.hub.gallery.excel.common.regdate` | 등록일시 | Regist date | Regist data | **Data rejestracji** |
| `awx.hub.gallery.excel.mcp.desc` | MCP 설명 | MCP description | MCP opis | **Opis MCP** |
| `awx.hub.gallery.excel.mcp.name` | MCP명 | MCP name | MCP nazwa | **Nazwa MCP** |
| `awx.hub.gallery.excel.mcp.type` | MCP 유형 | MCP type | MCP typ | **Typ MCP** |
| `awx.hub.gallery.excel.mcp.ver` | MCP버전 | MCP version | MCP wersja | **Wersja MCP** |
| `awx.hub.gallery.excel.model.name` | Model명 | Model name | Model nazwa | **Nazwa modelu** |
| `awx.hub.gallery.excel.model.type` | Model 유형 | Model type | Model typ | **Typ modelu** |
| `awx.hub.gallery.excel.model.ver` | Model버전 | Model version | Model wersja | **Wersja modelu** |
| `awx.hub.gallery.excel.router.name` | Router명 | Router name | Router nazwa | **Nazwa Router** |
| `awx.hub.gallery.excel.router.type` | Router 유형 | Router type | Router typ | **Typ Router** |
| `awx.hub.gallery.excel.router.ver` | Router버전 | Router version | Router wersja | **Wersja Router** |
| `awx.hub.gallery.excel.toolkit.desc` | App 설명 | App description | Aplikacja opis | **Opis App** |
| `awx.hub.gallery.excel.toolkit.name` | App 명 | App name | Aplikacja nazwa | **Nazwa App** |
| `awx.hub.gallery.excel.toolkit.type` | App 유형 | App type | Aplikacja typ | **Typ App** |
| `awx.hub.gallery.excel.toolkit.ver` | App 버전 | App version | Aplikacja wersja | **Wersja App** |
| `awx.hub.gallery.mcp.connectToolFailed` | 도구가져오기에 실패하였습니다.⏎오류 : {0} | Failed to fetch tool.⏎Error : {0} | Nie udało się fetch narzędzie.⏎Błąd : {0} | **Nie udało się pobrać narzędzi.⏎Błąd : {0}** |
| `awx.hub.gallery.mcp.err.001` | Remote MCP를 찾을 수 없습니다. | Remote MCP cannot be found. | Remote MCP nie może być found. | **Nie znaleziono Remote MCP.** |
| `awx.hub.gallery.mcp.err.003` | {0} 값이 유효하지 않습니다. | {0} value is invalid. | {0} wartość jest nieprawidłowe. | **Wartość {0} jest nieprawidłowa.** |
| `awx.hub.gallery.mcp.err.010` | toolList 내 toolNm은 unique해야 합니다. | toolNm within toolList must be unique. | toolNm w toolList musi być unique. | **toolNm w toolList musi być unikalny.** |
| `awx.hub.gallery.mcp.err.020` | Studio Tools에 등록된 RemoteMCP는 삭제가 불가합니다. | Remote MCP registered with Studio Tools cannot be deleted. | Remote MCP zarejestrowano z Studio Tools nie może być usunięto. | **Nie można usunąć Remote MCP zarejestrowanego w Studio Tools.** |
| `awx.hub.observability.acl.err.002` | 접근 허용 권한은 필수 값입니다. | Access permission is required. | Dostęp uprawnienie jest wymagane. | **Uprawnienie dostępu jest wymagane.** |
| `awx.hub.observability.externalai.access.err.invalidUseYn` | 활성 여부(useYn)는 Y 또는 N 이어야 합니다. | useYn must be 'Y' or 'N'. | useYn musi być 'Y' lub 'N'. | **useYn musi mieć wartość Y lub N.** |
| `awx.hub.observability.externalai.raw.col.orgCd` | 조직코드 | Org Code | Org Kod | **Kod organizacji** |
| `awx.hub.observability.externalai.raw.col.orgPath` | 조직경로 | Org Path | Org Ścieżka | **Ścieżka organizacji** |
| `awx.hub.observability.externalai.raw.col.tokenInput` | input토큰 | Input Tokens | Wejście Tokens | **Tokeny wejściowe** |
| `awx.hub.observability.externalai.raw.col.tokenOutput` | output토큰 | Output Tokens | Wyjście Tokens | **Tokeny wyjściowe** |
| `awx.hub.observability.externalai.raw.col.usageDatetime` | 사용일시 | Usage Date | Użycie Data | **Data użycia** |
| `awx.hub.observability.externalai.usage.err.invalidOrgAggLevel` | orgAggLevel 은 1~5 사이여야 합니다. | orgAggLevel must be between 1 and 5. | orgAggLevel musi być between 1 i 5. | **orgAggLevel musi mieć wartość od 1 do 5.** |
| `awx.hub.observability.externalai.usage.err.invalidTargetLevel` | targetLevel 은 1~5 사이여야 합니다. | targetLevel must be between 1 and 5. | targetLevel musi być between 1 i 5. | **targetLevel musi mieć wartość od 1 do 5.** |
| `awx.hub.observability.grafana.err.prometheus` | Grafana Prometheus 조회 중 오류가 발생했습니다. | An error occurred while querying Grafana Prometheus. | Wystąpił błąd podczas querying Grafana Prometheus. | **Wystąpił błąd podczas odpytywania Grafana Prometheus.** |
| `awx.hub.observability.grafana.err.tagValues` | Grafana Tempo 태그 값 조회 중 오류가 발생했습니다. | An error occurred while retrieving Grafana Tempo tag values. | Wystąpił błąd podczas retrieving Grafana Tempo tag values. | **Wystąpił błąd podczas pobierania wartości tagów Grafana Tempo.** |
| `awx.hub.observability.grafana.err.traceDetail` | Grafana Trace 상세 조회 중 오류가 발생했습니다. | An error occurred while retrieving Grafana trace details. | Wystąpił błąd podczas retrieving Grafana trace details. | **Wystąpił błąd podczas pobierania szczegółów Grafana Trace.** |
| `awx.hub.observability.grafana.err.traceSearch` | Grafana Trace 조회 중 오류가 발생했습니다. | An error occurred while querying Grafana traces. | Wystąpił błąd podczas querying Grafana traces. | **Wystąpił błąd podczas wyszukiwania Grafana Trace.** |
| `awx.hub.observability.metering.err.byEnvDailyTable` | 환경 일별 집계 조회 중 오류가 발생했습니다. | An error occurred while retrieving environment daily table data. | Wystąpił błąd podczas retrieving środowisko daily table dane. | **Wystąpił błąd podczas pobierania dziennego zestawienia według środowiska.** |
| `awx.hub.observability.metering.err.byEnvTable` | 환경 기준 상세 집계 조회 중 오류가 발생했습니다. | An error occurred while retrieving environment table data. | Wystąpił błąd podczas retrieving środowisko table dane. | **Wystąpił błąd podczas pobierania szczegółowego zestawienia według środowiska.** |
| `awx.hub.observability.metering.err.byModelDailyTable` | 모델 일별 집계 조회 중 오류가 발생했습니다. | An error occurred while retrieving model daily table data. | Wystąpił błąd podczas retrieving model daily table dane. | **Wystąpił błąd podczas pobierania dziennego zestawienia według modelu.** |
| `awx.hub.observability.metering.err.byModelTable` | 모델 기준 상세 집계 조회 중 오류가 발생했습니다. | An error occurred while retrieving model table data. | Wystąpił błąd podczas retrieving model table dane. | **Wystąpił błąd podczas pobierania szczegółowego zestawienia według modelu.** |
| `awx.hub.observability.metering.err.byProjectDailyTable` | 프로젝트 일별 집계 조회 중 오류가 발생했습니다. | An error occurred while retrieving project daily table data. | Wystąpił błąd podczas retrieving projekt daily table dane. | **Wystąpił błąd podczas pobierania dziennego zestawienia według projektu.** |
| `awx.hub.observability.metering.err.byProjectTable` | 프로젝트 기준 상세 집계 조회 중 오류가 발생했습니다. | An error occurred while retrieving project table data. | Wystąpił błąd podczas retrieving projekt table dane. | **Wystąpił błąd podczas pobierania szczegółowego zestawienia według projektu.** |
| `awx.hub.observability.metering.err.downloadByEnvTableExcel` | 환경 기준 상세 집계 Excel 다운로드 중 오류가 발생했습니다. | An error occurred while downloading environment table Excel. | Wystąpił błąd podczas downloading środowisko table Excel. | **Wystąpił błąd podczas pobierania pliku Excel szczegółowego zestawienia według środowiska.** |
| `awx.hub.observability.metering.err.downloadByModelTableExcel` | 모델 기준 상세 집계 Excel 다운로드 중 오류가 발생했습니다. | An error occurred while downloading model table Excel. | Wystąpił błąd podczas downloading model table Excel. | **Wystąpił błąd podczas pobierania pliku Excel szczegółowego zestawienia według modelu.** |
| `awx.hub.observability.metering.err.downloadByProjectTableExcel` | 프로젝트 기준 상세 집계 Excel 다운로드 중 오류가 발생했습니다. | An error occurred while downloading project table Excel. | Wystąpił błąd podczas downloading projekt table Excel. | **Wystąpił błąd podczas pobierania pliku Excel szczegółowego zestawienia według projektu.** |
| `awx.hub.observability.metering.err.downloadListExcel` | 미터링 목록 Excel 다운로드 중 오류가 발생했습니다. | An error occurred while downloading metering list Excel. | Wystąpił błąd podczas downloading pomiar lista Excel. | **Wystąpił błąd podczas pobierania pliku Excel listy pomiarów.** |
| `awx.hub.observability.metering.err.downloadStudioListExcel` | Studio 미터링 목록 Excel 다운로드 중 오류가 발생했습니다. | An error occurred while downloading Studio metering list Excel. | Wystąpił błąd podczas downloading Studio pomiar lista Excel. | **Wystąpił błąd podczas pobierania pliku Excel listy pomiarów Studio.** |
| `awx.hub.observability.metering.err.downloadStudioTableExcel` | Studio 집계 테이블 Excel 다운로드 중 오류가 발생했습니다. | An error occurred while downloading Studio metering table Excel. | Wystąpił błąd podczas downloading Studio pomiar table Excel. | **Wystąpił błąd podczas pobierania pliku Excel zestawienia Studio.** |
| `awx.hub.observability.metering.err.studioByModel` | Studio 모델별 토큰 사용량 조회 중 오류가 발생했습니다. | An error occurred while retrieving Studio token usage by model. | Wystąpił błąd podczas retrieving Studio token użycie przez model. | **Wystąpił błąd podczas pobierania zużycia tokenów Studio według modelu.** |
| `awx.hub.observability.metering.err.studioByModelTable` | Studio 모델 기준 집계 테이블 조회 중 오류가 발생했습니다. | An error occurred while retrieving Studio model table data. | Wystąpił błąd podczas retrieving Studio model table dane. | **Wystąpił błąd podczas pobierania zestawienia Studio według modelu.** |
| `awx.hub.observability.metering.err.studioByResource` | Studio 리소스별 토큰 사용량 조회 중 오류가 발생했습니다. | An error occurred while retrieving Studio token usage by resource. | Wystąpił błąd podczas retrieving Studio token użycie przez zasób. | **Wystąpił błąd podczas pobierania zużycia tokenów Studio według zasobu.** |
| `awx.hub.observability.metering.err.studioCallSource` | Studio callSource별 토큰 사용량 비중 조회 중 오류가 발생했습니다. | An error occurred while retrieving Studio call source token usage summary. | Wystąpił błąd podczas retrieving Studio wywołanie źródło token użycie podsumowanie. | **Wystąpił błąd podczas pobierania udziału zużycia tokenów Studio według callSource.** |
| `awx.hub.observability.metering.err.studioHistory` | Studio 토큰 사용량 이력 조회 중 오류가 발생했습니다. | An error occurred while retrieving Studio token usage history. | Wystąpił błąd podczas retrieving Studio token użycie historia. | **Wystąpił błąd podczas pobierania historii zużycia tokenów Studio.** |
| `awx.hub.observability.metering.err.tokenUsageByEnvSummary` | 환경별 토큰 사용량 요약 조회 중 오류가 발생했습니다. | An error occurred while retrieving token usage by environment. | Wystąpił błąd podczas retrieving token użycie przez środowisko. | **Wystąpił błąd podczas pobierania podsumowania zużycia tokenów według środowiska.** |
| `awx.hub.observability.metering.err.tokenUsageByPlatformSummary` | 플랫폼별 토큰 사용량 요약 조회 중 오류가 발생했습니다. | An error occurred while retrieving token usage by platform. | Wystąpił błąd podczas retrieving token użycie przez platform. | **Wystąpił błąd podczas pobierania podsumowania zużycia tokenów według platformy.** |
| `awx.hub.observability.metering.err.tokenUsageByProjectSummary` | 프로젝트별 토큰 사용량 요약 조회 중 오류가 발생했습니다. | An error occurred while retrieving token usage by project. | Wystąpił błąd podczas retrieving token użycie przez projekt. | **Wystąpił błąd podczas pobierania podsumowania zużycia tokenów według projektu.** |
| `awx.hub.observability.metering.err.tokenUsageHistory` | 토큰 사용량 이력 조회 중 오류가 발생했습니다. | An error occurred while retrieving token usage history. | Wystąpił błąd podczas retrieving token użycie historia. | **Wystąpił błąd podczas pobierania historii zużycia tokenów.** |
| `awx.hub.observability.metering.err.totalTokenUsage` | 총 토큰 사용량 조회 중 오류가 발생했습니다. | An error occurred while retrieving total token usage. | Wystąpił błąd podczas retrieving total token użycie. | **Wystąpił błąd podczas pobierania łącznego zużycia tokenów.** |
| `awx.hub.observability.metering.excel.header.agentName` | 에이전트명 | Agent Name | Agent Nazwa | **Nazwa agenta** |
| `awx.hub.observability.metering.excel.header.avgTokensPerRequest` | 요청당 평균 토큰 | Avg Tokens / Request | Avg Tokens / Żądanie | **Śr. tokenów / żądanie** |
| `awx.hub.observability.metering.excel.header.credentialId` | 크레덴셜 ID | Credential ID | Dane uwierzytelniające ID | **ID poświadczenia** |
| `awx.hub.observability.metering.excel.header.credentialName` | 크레덴셜명 | Credential Name | Dane uwierzytelniające Nazwa | **Nazwa poświadczenia** |
| `awx.hub.observability.metering.excel.header.endUserId` | 사용자 ID | User ID | Użytkownik ID | **ID użytkownika** |
| `awx.hub.observability.metering.excel.header.endUserName` | 사용자명 | User Name | Użytkownik Nazwa | **Nazwa użytkownika** |
| `awx.hub.observability.metering.excel.header.envId` | 환경 ID | Environment ID | Środowisko ID | **ID środowiska** |
| `awx.hub.observability.metering.excel.header.envName` | 환경명 | Environment Name | Środowisko Nazwa | **Nazwa środowiska** |
| `awx.hub.observability.metering.excel.header.envType` | 환경 유형 | Environment Type | Środowisko Typ | **Typ środowiska** |
| `awx.hub.observability.metering.excel.header.externalCallRatio` | 내부/외부 토큰 비율 | Internal/External Token Ratio | Internal/Zewnętrzne Token Ratio | **Stosunek tokenów wewn./zewn.** |
| `awx.hub.observability.metering.excel.header.flowName` | 플로우명 | Flow Name | Flow Nazwa | **Nazwa Flow** |
| `awx.hub.observability.metering.excel.header.inputTokens` | 입력 토큰 | Input Tokens | Wejście Tokens | **Tokeny wejściowe** |
| `awx.hub.observability.metering.excel.header.modelName` | 모델명 | Model Name | Model Nazwa | **Nazwa modelu** |
| `awx.hub.observability.metering.excel.header.modelType` | 모델 유형 | Model Type | Model Typ | **Typ modelu** |
| `awx.hub.observability.metering.excel.header.outputTokens` | 출력 토큰 | Output Tokens | Wyjście Tokens | **Tokeny wyjściowe** |
| `awx.hub.observability.metering.excel.header.ownerId` | 생성자 ID | Owner ID | Właściciel ID | **ID twórcy** |
| `awx.hub.observability.metering.excel.header.ownerName` | 생성자명 | Owner Name | Właściciel Nazwa | **Nazwa twórcy** |
| `awx.hub.observability.metering.excel.header.projectId` | 프로젝트 ID | Project ID | Projekt ID | **ID projektu** |
| `awx.hub.observability.metering.excel.header.projectIds` | 소속 프로젝트 ID | Project IDs | Projekt IDs | **ID projektów** |
| `awx.hub.observability.metering.excel.header.projectName` | 프로젝트명 | Project Name | Projekt Nazwa | **Nazwa projektu** |
| `awx.hub.observability.metering.excel.header.projectNames` | 소속 프로젝트명 | Project Names | Projekt Names | **Nazwy projektów** |
| `awx.hub.observability.metering.excel.header.requestCount` | 호출 건수 | Request Count | Żądanie Liczba | **Liczba żądań** |
| `awx.hub.observability.metering.excel.header.resourceId` | 리소스 ID | Resource ID | Zasób ID | **ID zasobu** |
| `awx.hub.observability.metering.excel.header.resourceName` | 리소스명 | Resource Name | Zasób Nazwa | **Nazwa zasobu** |
| `awx.hub.observability.metering.excel.header.resourceOwnerId` | 소유자 ID | Owner ID | Właściciel ID | **ID właściciela** |
| `awx.hub.observability.metering.excel.header.resourceOwnerName` | 소유자명 | Owner Name | Właściciel Nazwa | **Nazwa właściciela** |
| `awx.hub.observability.metering.excel.header.resourceType` | 리소스유형 | Resource Type | Zasób Typ | **Typ zasobu** |
| `awx.hub.observability.metering.excel.header.serviceNm` | 서비스명 | Service Name | Usługa Nazwa | **Nazwa usługi** |
| `awx.hub.observability.metering.excel.header.studioName` | Studio명 | Studio Name | Studio Nazwa | **Nazwa Studio** |
| `awx.hub.observability.metering.excel.header.totalTokens` | 전체 토큰 | Total Tokens | Razem Tokens | **Łącznie tokenów** |
| `awx.hub.observability.metering.excel.sheet.byEnv` | 환경별 토큰 사용량 | Token Usage by Environment | Token Użycie przez Środowisko | **Zużycie tokenów wg środowiska** |
| `awx.hub.observability.metering.excel.sheet.byModel` | 모델별 토큰 사용량 | Token Usage by Model | Token Użycie przez Model | **Zużycie tokenów wg modelu** |
| `awx.hub.observability.metering.excel.sheet.byProject` | 프로젝트별 토큰 사용량 | Token Usage by Project | Token Użycie przez Projekt | **Zużycie tokenów wg projektu** |
| `awx.hub.observability.metering.excel.sheet.list` | 미터링 원본 데이터 | Metering Raw Data | Pomiar Raw Dane | **Dane surowe pomiaru** |
| `awx.hub.observability.metering.excel.sheet.studioList` | Studio 미터링 원본 데이터 | Studio Metering Raw Data | Studio Pomiar Raw Dane | **Dane surowe pomiaru Studio** |
| `awx.hub.observability.metering.excel.sheet.studioTable` | Studio 미터링 집계 테이블 | Studio Metering Table | Studio Pomiar Table | **Zestawienie pomiaru Studio** |
| `awx.hub.observability.metering.excel.summary.callSourceFilter` | 호출 출처 | Call source | Wywołanie źródło | **Źródło wywołania** |
| `awx.hub.observability.metering.excel.summary.credentialIdFilter` | 크레덴셜 | Credential | Dane uwierzytelniające | **Poświadczenie** |
| `awx.hub.observability.metering.excel.summary.envNameFilter` | 환경명 필터 | Environment Name Filter | Środowisko Nazwa Filtr | **Filtr nazwy środowiska** |
| `awx.hub.observability.metering.excel.summary.envTypeFilter` | 환경 유형 | Environment type | Środowisko typ | **Typ środowiska** |
| `awx.hub.observability.metering.excel.summary.modelNameFilter` | 모델명 | Model name | Model nazwa | **Nazwa modelu** |
| `awx.hub.observability.metering.excel.summary.modelType` | 모델 유형 | Model Type | Model Typ | **Typ modelu** |
| `awx.hub.observability.metering.excel.summary.modelTypeFilter` | 모델 유형 | Model type | Model typ | **Typ modelu** |
| `awx.hub.observability.metering.excel.summary.resourceTypeFilter` | 리소스 유형 | Resource type | Zasób typ | **Typ zasobu** |
| `awx.hub.observability.metric.label.cpu` | CPU 사용률 | CPU usage | CPU użycie | **Wykorzystanie CPU** |
| `awx.hub.observability.metric.label.durationAboveThreshold` | 임계 초과 지속 | Time above threshold | Czas above threshold | **Czas powyżej progu** |
| `awx.hub.observability.metric.label.e2e` | E2E 요청 지연 | End-to-end request latency | End-to-end żądanie latency | **Opóźnienie żądania E2E** |
| `awx.hub.observability.metric.label.errorRate` | 오류율 | Error rate | Błąd rate | **Współczynnik błędów** |
| `awx.hub.observability.metric.label.gpu` | GPU 사용률 | GPU usage | GPU użycie | **Wykorzystanie GPU** |
| `awx.hub.observability.metric.label.inputTokens` | 입력 토큰 | Input tokens | Wejście tokens | **Tokeny wejściowe** |
| `awx.hub.observability.metric.label.ioRatio` | 입출력 비율 | Input/output ratio | Wejście/wyjście ratio | **Stosunek wejścia/wyjścia** |
| `awx.hub.observability.metric.label.memory` | Memory 사용률 | Memory usage | Pamięć użycie | **Wykorzystanie pamięci** |
| `awx.hub.observability.metric.label.outputTokens` | 출력 토큰 | Output tokens | Wyjście tokens | **Tokeny wyjściowe** |
| `awx.hub.observability.metric.label.p50` | P50 응답시간 | P50 response time | P50 odpowiedź czas | **Czas odpowiedzi P50** |
| `awx.hub.observability.metric.label.p95` | P95 응답시간 | P95 response time | P95 odpowiedź czas | **Czas odpowiedzi P95** |
| `awx.hub.observability.metric.label.p99` | P99 응답시간 | P99 response time | P99 odpowiedź czas | **Czas odpowiedzi P99** |
| `awx.hub.observability.metric.label.requestCount` | 총 요청 건수 | Total requests | Razem requests | **Łączna liczba żądań** |
| `awx.hub.observability.metric.label.tokenUsage` | 총 토큰 | Total tokens | Razem tokens | **Łącznie tokenów** |
| `awx.hub.observability.performance.err.durationUnitInvalid` | duration 단위가 잘못되었습니다. | Duration unit is invalid. | Duration unit jest nieprawidłowe. | **Jednostka duration jest nieprawidłowa.** |
| `awx.hub.observability.performance.err.instantMetrics` | 즉시 성능 메트릭 조회 중 오류가 발생했습니다. | An error occurred while retrieving instant performance metrics. | Wystąpił błąd podczas retrieving instant performance metrics. | **Wystąpił błąd podczas pobierania bieżących metryk wydajności.** |
| `awx.hub.observability.performance.err.windowInvalid` | window 형식이 잘못되었습니다. 예: 5m, 1h, 24h | window format is invalid. Example: 5m, 1h, 24h | window format jest nieprawidłowe. Example: 5m, 1h, 24h | **Format window jest nieprawidłowy. Przykład: 5m, 1h, 24h** |
| `awx.hub.observability.studio.err.userSearch` | Studio 사용자 검색 호출 중 오류가 발생했습니다. | An error occurred while calling Studio user search. | Wystąpił błąd podczas calling Studio użytkownik wyszukiwanie. | **Wystąpił błąd podczas wywoływania wyszukiwania użytkowników Studio.** |
| `awx.hub.observability.trace.err.dashboardSearch` | Grafana Dashboard 검색 중 오류가 발생했습니다. | An error occurred while searching Grafana dashboards. | Wystąpił błąd podczas searching Grafana dashboards. | **Wystąpił błąd podczas wyszukiwania Grafana Dashboard.** |
| `awx.hub.observability.trace.err.detail` | Trace 상세 조회 중 오류가 발생했습니다. | An error occurred while retrieving trace details. | Wystąpił błąd podczas retrieving trace details. | **Wystąpił błąd podczas pobierania szczegółów Trace.** |
| `awx.hub.observability.trace.err.list` | Trace 조회 중 오류가 발생했습니다. | An error occurred while retrieving traces. | Wystąpił błąd podczas retrieving traces. | **Wystąpił błąd podczas pobierania Trace.** |
| `awx.hub.observability.trace.err.serviceNames` | 서비스명 목록 조회 중 오류가 발생했습니다. | An error occurred while retrieving service names. | Wystąpił błąd podczas retrieving usługa names. | **Wystąpił błąd podczas pobierania listy nazw usług.** |
| `awx.hub.observability.trace.err.spanNames` | 스팬명 목록 조회 중 오류가 발생했습니다. | An error occurred while retrieving span names. | Wystąpił błąd podczas retrieving span names. | **Wystąpił błąd podczas pobierania listy nazw spanów.** |
| `awx.hub.publicatft.invalidreq` | 잘못된 요청입니다. | Invalid request. | Invalid żądanie. | **Nieprawidłowe żądanie.** |
| `awx.hub.source.clusterid.req` | 클러스터 ID는 필수입니다. | Cluster ID is required. | Cluster ID jest wymagane. | **ID klastra jest wymagane.** |
| `awx.kl.chunker.process.copy` | 배포-클러스터 복사 | Deploy - Cluster Copy | Wdróż - Cluster Kopiuj | **Wdrożenie - kopiowanie klastra** |
| `awx.kl.chunker.process.copyTest` | 배포-검증/테스트 | Deploy - Verification/Test | Wdróż - Verification/Test | **Wdrożenie - weryfikacja/test** |
| `awx.kl.chunker.process.create` | 신규-환경구성 | New - Environment Setup | Nowe - Środowisko Setup | **Nowe - konfiguracja środowiska** |
| `awx.kl.chunker.process.deploy` | 신규-배포 | New - Deploy | Nowe - Wdróż | **Nowe - wdrożenie** |
| `awx.kl.chunker.process.modifyCreate` | 프로그램 수정-환경구성 | Program Modify - Environment Setup | Program Modify - Środowisko Setup | **Modyfikacja programu - konfiguracja środowiska** |
| `awx.kl.chunker.process.modifyDeploy` | 프로그램 수정-배포 | Program Modify - Deploy | Program Modify - Wdróż | **Modyfikacja programu - wdrożenie** |
| `awx.kl.chunker.process.test` | 신규-검증/테스트 | New - Verification/Test | Nowe - Verification/Test | **Nowe - weryfikacja/test** |
| `awx.kl.parser.process.copy` | 배포-클러스터 복사 | Deploy - Cluster Copy | Wdróż - Cluster Kopiuj | **Wdrożenie - kopiowanie klastra** |
| `awx.kl.parser.process.copyTest` | 배포-검증/테스트 | Deploy - Verification/Test | Wdróż - Verification/Test | **Wdrożenie - weryfikacja/test** |
| `awx.kl.parser.process.create` | 신규-환경구성 | New - Environment Setup | Nowe - Środowisko Setup | **Nowe - konfiguracja środowiska** |
| `awx.kl.parser.process.deploy` | 신규-배포 | New - Deploy | Nowe - Wdróż | **Nowe - wdrożenie** |
| `awx.kl.parser.process.modifyCreate` | 프로그램 수정-환경구성 | Program Modify - Environment Setup | Program Modify - Środowisko Setup | **Modyfikacja programu - konfiguracja środowiska** |
| `awx.kl.parser.process.modifyDeploy` | 프로그램 수정-배포 | Program Modify - Deploy | Program Modify - Wdróż | **Modyfikacja programu - wdrożenie** |
| `awx.kl.parser.process.test` | 신규-검증/테스트 | New - Verification/Test | Nowe - Verification/Test | **Nowe - weryfikacja/test** |
| `awx.kl.project.hist.retryDone` | 삭제 단계 재시도가 완료되었습니다. | The delete step retry has been completed. | Usuń step retry został zakończony. | **Ponowienie kroku usuwania zostało zakończone.** |
| `awx.kl.project.hist.stepDone` | {0}가 완료되었습니다. | {0} has been completed. | {0} został zakończony. | **{0} zostało zakończone.** |
| `awx.kl.project.step.analysisEnvironmentDelete` | 분석환경 삭제 | Analysis Environment Deletion | Analiza Środowisko Usuwanie | **Usuwanie środowiska analitycznego** |
| `awx.kl.project.step.complete` | 완료 | Completed | Ukończono | **Zakończono** |
| `awx.kl.project.step.metaDataCollectorDelete` | Meta 데이터(Collector) 삭제 | Meta Data (Collector) Deletion | Meta Dane (Collector) Usuwanie | **Usuwanie metadanych (Collector)** |
| `awx.kl.project.step.metaDataPortalDelete` | Meta 데이터(Portal) 삭제 | Meta Data (Portal) Deletion | Meta Dane (Portal) Usuwanie | **Usuwanie metadanych (Portal)** |
| `awx.kl.project.step.obsStorageInterfaceDelete` | OBS 외부 데이터 삭제 | OBS External Data Deletion | OBS Zewnętrzne Dane Usuwanie | **Usuwanie danych zewnętrznych OBS** |
| `awx.kl.project.step.obsStorageInternalDelete` | OBS 내부 데이터 삭제 | OBS Internal Data Deletion | OBS Internal Dane Usuwanie | **Usuwanie danych wewnętrznych OBS** |
| `awx.kl.project.step.projectDelete` | 프로젝트 삭제 | Project Deletion | Projekt Usuwanie | **Usuwanie projektu** |
| `awx.kl.project.step.projectVerify` | 프로젝트 검증 | Project Verification | Projekt Verification | **Weryfikacja projektu** |
| `awx.kl.project.step.stagingDatasetDelete` | 내부 데이터셋 삭제 | Internal Dataset Deletion | Internal Zestaw danych Usuwanie | **Usuwanie wewnętrznego zbioru danych** |
| `awx.kl.project.step.trainDatasetDelete` | 학습 데이터 삭제 | Training Data Deletion | Trenowanie Dane Usuwanie | **Usuwanie danych treningowych** |
| `awx.kl.project.step.uploadDatasetDelete` | 외부 데이터셋 삭제 | External Dataset Deletion | Zewnętrzne Zestaw danych Usuwanie | **Usuwanie zewnętrznego zbioru danych** |
| `awx.kl.project.step.vectorDataDelete` | Vector 데이터 삭제 | Vector Data Deletion | Vector Dane Usuwanie | **Usuwanie danych Vector** |
| `awx.kl.widgetsave` | 위젯 설정을 저장하는 중 에러가 발생했습니다. | Error occurred while saving widgets. | Błąd occurred podczas saving widgets. | **Wystąpił błąd podczas zapisywania ustawień widżetów.** |
| `awx.refiner.artifact.update.fail.nounitmodel` | Fine-tuned 모델의 아티팩트는 단위모델이 필수입니다. | Fine-tuned Artifact must have unit model list. | Fine-tuned Artefakt must have unit model lista. | **Artefakt modelu Fine-tuned musi zawierać model jednostkowy.** |
| `awx.refiner.basemodel.submodel.notfound` | 하위 구성 모델 정보가 없습니다. | There is no sub model information. | Nie ma sub model informacje. | **Brak informacji o modelach składowych.** |
| `big.248.datatype` | 데이터타입 | Data Type | Dane Typ | **Typ danych** |
| `builder.unitmodel.localfile.upload.fail` | 단위모델 로컬파일 업로드 실패 | Failed to upload unit model local files | Nie udało się prześlij unit model local pliki | **Nie udało się przesłać plików lokalnych modelu jednostkowego** |
| `com.163.processttus` | 처리상태 | Processing Status | Przetwarzanie Status | **Status przetwarzania** |
| `com.370.modelvel` | 모델버전 | Model Version | Model Wersja | **Wersja modelu** |
| `com.747.countrycd` | 국가 | Country Code | Country Kod | **Kod kraju** |
| `com.753.timezone` | 타임존 | Time Zone | Czas Zone | **Strefa czasowa** |
| `com.765.billdept` | 청구부서 | Billing Department | Rozliczenia Department | **Dział rozliczeniowy** |
| `common.message.deleteSuccess` | 성공적으로 삭제되었습니다. | successfully deleted. | pomyślnie usunięto. | **Pomyślnie usunięto.** |
| `common.message.processSuccess` | 처리되었습니다. | successfully processed. | pomyślnie processed. | **Pomyślnie przetworzono.** |
| `common.message.saveSuccess` | 성공적으로 저장되었습니다. | successfully saved. | pomyślnie saved. | **Pomyślnie zapisano.** |
| `configdesc.auth.ipband.userauthlevel` | SAU:SAU 권한 적용. CAU:SAU,CAU 권한 적용. GU:모든 권한 적용 | SAU:SAU authority applied. CAU:SAU,CAU authority applied. GU:All authority applied | SAU:SAU authority applied. CAU:SAU,CAU authority applied. GU:Wszystkie authority applied | **SAU: stosowane uprawnienia SAU. CAU: stosowane uprawnienia SAU, CAU. GU: stosowane wszystkie uprawnienia** |
| `configdesc.connection.connect.timeout` | Portal에서 Http Client 생성시, 연결 최대 시간(초) | Portal Http Client creation, Connect timeout (sec) | Portal Http Klient creation, Connect limit czasu (sec) | **Limit czasu połączenia przy tworzeniu Http Client w Portalu (sek.)** |
| `configdesc.connection.keep.alive.duration` | Portal에서 Http Client 생성시, 유휴 커넥션 유지 시간(초) | Portal Http Client creation, Idle keep-alive duration (sec) | Portal Http Klient creation, Idle keep-alive duration (sec) | **Czas utrzymywania bezczynnego połączenia (keep-alive) przy tworzeniu Http Client w Portalu (sek.)** |
| `configdesc.connection.pool.max.idle` | Portal에서 Http Client 생성시, 최대 유휴 커넥션 수 | Portal Http Client creation, Max idle connections | Portal Http Klient creation, Maks. idle connections | **Maksymalna liczba bezczynnych połączeń przy tworzeniu Http Client w Portalu** |
| `configdesc.connection.read.timeout` | Portal에서 Http Client 생성시, 응답 대기 시간(초) | Portal Http Client creation, Read timeout (sec) | Portal Http Klient creation, Odczyt limit czasu (sec) | **Limit czasu oczekiwania na odpowiedź przy tworzeniu Http Client w Portalu (sek.)** |
| `configdesc.connection.write.timeout` | Portal에서 Http Client 생성시, 요청 전송 시간(초) | Portal Http Client creation, Write timeout (sec) | Portal Http Klient creation, Write limit czasu (sec) | **Limit czasu wysyłania żądania przy tworzeniu Http Client w Portalu (sek.)** |
| `configdesc.email.from.address` | 메일 발신자 주소 | Sender email address | Sender email adres | **Adres e-mail nadawcy** |
| `configdesc.jupyter.download.disable` | true : jupyterlab 다운로드 불가능 false : 다운로드 가능 | true: jupyterlab download disabled, false: jupyterlab upload enabled | true: jupyterlab pobierz disabled, false: jupyterlab prześlij włączone | **true: pobieranie w jupyterlab wyłączone, false: pobieranie włączone** |
| `configdesc.jupyter.upload.disable` | true : jupyterlab 업로드 불가능 false : 업로드 가능 | true: jupyterlab upload disabled, false: jupyterlab upload enabled | true: jupyterlab prześlij disabled, false: jupyterlab prześlij włączone | **true: przesyłanie w jupyterlab wyłączone, false: przesyłanie włączone** |
| `configdesc.keycloak.syncUser.pull.useYn` | Keycloak 사용자 동기화 여부(pull) | Keycloak User Synchronization userYn(pull) | Keycloak Użytkownik Synchronization userYn(pull) | **Czy synchronizować użytkowników Keycloak (pull)** |
| `configdesc.linklogin.use.default` | SLO(link-login) 사용 여부 | Use default SLO(link-login) | Użycie default SLO(link-login) | **Czy używać SLO (link-login)** |
| `configdesc.quartz.job.create.enable.yn` | Quartz Job 등록 활성화 여부(Y/N) | Quartz Job Create Enable(Y/N) | Quartz Zadanie Utwórz Włącz(Y/N) | **Czy włączyć rejestrację Quartz Job (Y/N)** |
| `configdesc.quartz.job.datapurge.retention` | Quartz Job 데이터 퍼지 디폴트 기간 | Quartz Job data purge default retention | Quartz Zadanie dane purge default przechowywanie | **Domyślny okres przechowywania danych Quartz Job przed czyszczeniem** |
| `configdesc.quartz.job.package` | Quartz Job 패키지 경로 | Quartz Job Directory Path | Quartz Zadanie Katalog Ścieżka | **Ścieżka pakietu Quartz Job** |
| `configdesc.unuser.delete.period` | 미사용 계정 자동 삭제 기간 (일 단위) | Inactive account auto-deletion period (in days) | Nieaktywne konto auto-deletion period (in days) | **Okres automatycznego usuwania nieaktywnych kont (w dniach)** |
| `configdesc.unuser.lock.period` | 미사용 계정 자동 잠금 기간 (일 단위) | Inactive account auto-lock period (in days) | Nieaktywne konto auto-lock period (in days) | **Okres automatycznej blokady nieaktywnych kont (w dniach)** |
| `dlp.104.registrdate` | 등록일자 | Creation Date | Creation Data | **Data utworzenia** |
| `dlp.152.lbldatasetid` | 데이터셋ID | DataSet Id | zestaw danych Id | **ID zbioru danych** |
| `dlp.153.lbldatasetnm` | 데이터셋명 | DataSet Name | zestaw danych Nazwa | **Nazwa zbioru danych** |
| `dlp.189.msgprojectperiod` | 프로젝트 기간을 확인해 주세요. | Please check project period | Sprawdź projekt period | **Sprawdź okres projektu.** |
| `dlp.296.notiprjdel` | 프로젝트 삭제 알림 | Project deletion notification | Projekt usuwanie notification | **Powiadomienie o usunięciu projektu** |
| `dlp.323.msganlyenvexpiremailtitle` | 개발환경 사용예정기간 만료 안내메일 입니다. | Development environment expiring notice email | Deweloperskie środowisko expiring powiadomienie email | **Powiadomienie e-mail o zbliżającym się końcu okresu użytkowania środowiska deweloperskiego** |
| `dlp.335.msganlyenvstop` | 개발환경 정지 처리중 입니다. | Stop Processing | Stop Przetwarzanie | **Trwa zatrzymywanie środowiska deweloperskiego.** |
| `dlp.376.lblusageqty` | 사용량 | Usage Qty | Użycie Qty | **Zużycie** |
| `dlp.395.lblaprvhistid` | 승인변경이력ID   | Approval History ID | Zatwierdzenie Historia ID | **ID historii zatwierdzenia** |
| `dlp.399.lblaprvhisttype` | 승인변경유형     | Approval History Type | Zatwierdzenie Historia Typ | **Typ zmiany zatwierdzenia** |
| `dlp.494.lblInferModelStatus` | 아티팩트 상태 | Artifact Status | Artefakt Status | **Status artefaktu** |
| `dlp.510.lblInferModelImgPath` | 아티팩트 이미지 | Artifact Image | Artefakt Obraz | **Obraz artefaktu** |
| `dlp.6.lblprojectcont` | 프로젝트설명 | Project Desc | Projekt Desc | **Opis projektu** |
| `dlp.612.Aanalysistasknm` | 프로젝트명 | Analysis Task Name  | Analiza Task Nazwa  | **Nazwa projektu** |
| `dlp.772.lblinfersvcnm` | 서비스명 | Service Name | Usługa Nazwa | **Nazwa usługi** |
| `dlp.802.lblmodelnm` | 모델명 | Model Name | Model Nazwa | **Nazwa modelu** |
| `dlp.94.imgid` | 이미지ID | Image ID | Obraz ID | **ID obrazu** |
| `dlp.95.imgnm` | 이미지명 | Image name | Obraz nazwa | **Nazwa obrazu** |
| `dlp.973.imgsavesuccess` | 이미지 저장에 성공했습니다. | successfully saved image | pomyślnie saved obraz | **Obraz został zapisany.** |
| `dlp.986.successfullySavedCustomImg` | 커스텀 이미지 저장을 완료했습니다. | Successfully saved custom image. | Sukcesfully saved custom obraz. | **Obraz niestandardowy został zapisany.** |
| `dlp.987.failedToSavedCustomImg` | 커스텀 이미지 저장에 실패했습니다. | failed to save custom image. | Nie udało się zapisz custom obraz. | **Nie udało się zapisać obrazu niestandardowego.** |
| `dlp.995.imgdeletefail` | 저장된 이미지 삭제에 실패했습니다. | Failed to delete saved image | Nie udało się usuń saved obraz | **Nie udało się usunąć zapisanego obrazu.** |
| `err.13.isInvalid` | {0}는 유효하지 않습니다. | {0} is invalid. | {0} jest nieprawidłowe. | **{0} jest nieprawidłowy.** |
| `err.24.uplDataFile` | 데이터 파일 업로드 중 예외가 발생했습니다. | Exception occurred while upload data files. | Wyjątek occurred podczas prześlij dane pliki. | **Wystąpił wyjątek podczas przesyłania plików danych.** |
| `err.3.duplicateInfo` | 중복된 정보가 있습니다. | Duplicated information exists. | Duplicated informacje exists. | **Istnieją zduplikowane informacje.** |
| `err.32.failUpdateGpuConfigmap` | GPU ConfigMap 업데이트에 실패했습니다. | Failed to update GPU ConfigMap. | Nie udało się aktualizacja GPU ConfigMap. | **Nie udało się zaktualizować GPU ConfigMap.** |
| `err.7.isRequired` | {0}는 필수입니다. | {0} is required. | {0} jest wymagane. | **{0} jest wymagany.** |
| `err.personalagent.accessinfo.itemRequired` | 접속 항목 코드는 필수입니다. | Access item code is required. | Dostęp item kod jest wymagane. | **Kod elementu dostępu jest wymagany.** |
| `err.personalagent.clientReqUuid.required` | client 요청 UUID는 필수입니다. | Client request UUID is required. | Klient żądanie UUID jest wymagane. | **UUID żądania klienta jest wymagany.** |
| `err.personalagent.connection.mappingRequiredWhenActive` | 운영중(ACTIVE) 상태에서는 서비스 맵핑을 비울 수 없습니다. | Service mapping cannot be empty while ACTIVE. | Usługa mapowanie nie może być empty podczas ACTIVE. | **W stanie ACTIVE mapowanie usługi nie może być puste.** |
| `err.personalagent.duplicate.conflict` | 이미 처리된 중복 요청입니다. | Duplicate request. | Duplikat żądanie. | **Zduplikowane żądanie zostało już przetworzone.** |
| `err.personalagent.name.required` | 명칭(타이틀)은 필수입니다. | Name (title) is required. | Nazwa (title) jest wymagane. | **Nazwa (tytuł) jest wymagana.** |
| `errors.invalid` | {0}은(는) 유효하지 않은 값입니다. | {0}is invalid. | {0}jest nieprawidłowe. | **{0} jest nieprawidłowy.** |
| `errors.required` | {0}은(는) 필수 입력값입니다. | {0}is required. | {0}jest wymagane. | **{0} jest wymagany.** |
| `genkl.notifyDocStoreStatus.mail.title` | 문서 수집 일시 중지 | Document Collection Temporarily Suspended | Dokument Kolekcja Temporarily Suspended | **Zbieranie dokumentów tymczasowo wstrzymane** |
| `genkl.sportal.err.PARSER_DETAIL_NOT_FOUND` | {0} Parser 정보를 찾을 수 없습니다. | {0} Parser information cannot be found. | {0} Parser informacje nie może być found. | **Nie znaleziono informacji o Parser {0}.** |
| `gentext.aiservice.service.name` | Agent 명 | Agent Name | Agent Nazwa | **Nazwa agenta** |
| `gentext.aiservice.service.type` | Agent 유형 | Agent Type | Agent Typ | **Typ agenta** |
| `gentext.llmops.train.confirmModelName` | 확정모델명 | Confirm Model Name | Potwierdź Model Nazwa | **Nazwa potwierdzonego modelu** |
| `gentext.llmops.train.date` | 학습일 | Training Date | Trenowanie Data | **Data trenowania** |
| `gentext.llmops.train.name` | 학습명 | Training Title | Trenowanie Title | **Nazwa trenowania** |
| `gentext.llmops.train.status` | 학습 상태 | Training Status | Trenowanie Status | **Status trenowania** |
| `gentext.llmops.train.trainingData` | 학습 데이터 | Training Data | Trenowanie Dane | **Dane treningowe** |
| `gentext.metering.label.callcountsum` | 호출 건수 합계 | Total Calls | Razem Calls | **Łączna liczba wywołań** |
| `gentext.metering.label.inputtoken` | Input 토큰 | Input Token | Wejście Token | **Tokeny wejściowe** |
| `gentext.metering.label.inputtokensum` | input 토큰량 합계 | Total Input Tokens | Razem Wejście Tokens | **Łącznie tokenów wejściowych** |
| `gentext.metering.label.modeltype` | 모델 유형 | Model Type | Model Typ | **Typ modelu** |
| `gentext.metering.label.modulename` | 모듈명 | Module Name | Module Nazwa | **Nazwa modułu** |
| `gentext.metering.label.outputtoken` | Output 토큰 | Output Token | Wyjście Token | **Tokeny wyjściowe** |
| `gentext.metering.label.outputtokensum` | Output 토큰량 합계 | Total Output Tokens | Razem Wyjście Tokens | **Łącznie tokenów wyjściowych** |
| `gentext.metering.label.tokensum` | 토큰량 합계 | Total Tokens | Razem Tokens | **Łącznie tokenów** |
| `gpu.profile.message.cannotDeleteBuiltInProfile` | 기본 제공 프로파일은 삭제할 수 없습니다. | Built-in profile cannot be deleted. | Built-in profile nie może być usunięto. | **Nie można usunąć wbudowanego profilu.** |
| `gpu.profile.message.cannotUpdateBuiltInProfile` | 기본 제공 프로파일은 업데이트할 수 없습니다. | Built-in profile cannot be updated. | Built-in profile nie może być zaktualizowano. | **Nie można zaktualizować wbudowanego profilu.** |
| `gpuvirtual.err.invalidProfileType` | 잘못된 프로파일 타입입니다. | Invalid profile type. | Invalid profile typ. | **Nieprawidłowy typ profilu.** |
| `gpuvirtual.err.invalidViewType` | 잘못된 뷰 타입입니다. | Invalid view type. | Invalid view typ. | **Nieprawidłowy typ widoku.** |
| `impex.hist.deleteDone` | IMPEX 삭제 완료 | Impex deletion completed | Impex usuwanie ukończono | **Usuwanie IMPEX zakończone** |
| `impex.hist.deleteReq` | IMPEX 삭제 요청 | Impex deletion requested | Impex usuwanie żądane | **Zażądano usunięcia IMPEX** |
| `impex.hist.downloadDone` | 다운로드 완료 | Download completed | Pobierz ukończono | **Pobieranie zakończone** |
| `impex.hist.exportCreate` | EXPORT 신규등록 | Export created | Eksport utworzono | **Utworzono EXPORT** |
| `impex.hist.exportUpdate` | EXPORT 수정 | Export updated | Eksport zaktualizowano | **Zaktualizowano EXPORT** |
| `impex.hist.import.completed` | Import 수행이 정상 완료되었습니다. | Import completed successfully. | Import ukończono pomyślnie. | **Import został zakończony pomyślnie.** |
| `impex.hist.import.err.artifactComplete` | 완료 요청에 실패하였습니다. | Completion request failed. | Completion żądanie niepowodzenie. | **Żądanie zakończenia nie powiodło się.** |
| `impex.hist.import.err.metaParsing` | meta 정보 확인에 실패했습니다. | Failed to verify meta information. | Nie udało się verify meta informacje. | **Nie udało się zweryfikować informacji meta.** |
| `impex.hist.import.err.modelSave` | [{0}] {1} - Import 중 오류가 발생했습니다. | [{0}] {1} - An error occurred during import. | [{0}] {1} - Wystąpił błąd podczas import. | **[{0}] {1} - Wystąpił błąd podczas importu.** |
| `impex.hist.import.warn.inferModelConvert` | 변환 요청에 실패하였습니다. | Conversion request failed. | Conversion żądanie niepowodzenie. | **Żądanie konwersji nie powiodło się.** |
| `impex.hist.importCreate` | IMPORT 신규등록 | Import created | Import utworzono | **Utworzono IMPORT** |
| `impex.hist.restartReq` | 재실행 요청 | Re-execution requested | Re-execution żądane | **Zażądano ponownego wykonania** |
| `inference.deployhist.modelRollbackCompleteVersion` | 아티팩트 롤백 완료: 버전 {0} | Artifact rollback completed: version {0} | Artefakt rollback ukończono: wersja {0} | **Wycofanie artefaktu zakończone: wersja {0}** |
| `inference.deployhist.modelRollbackStartVersion` | 아티팩트 롤백 시작: 버전 {0} | Artifact rollback started: version {0} | Artefakt rollback uruchomiono: wersja {0} | **Rozpoczęto wycofanie artefaktu: wersja {0}** |
| `inference.deployhist.modelUpgradeCancelEndpointCleanupFail` | 모델 버전: {0} 업그레이드 취소 오류 - Endpoint 정리 실패 | Model version: {0} upgrade cancel error - endpoint cleanup failed | Model wersja: {0} upgrade anuluj błąd - endpoint cleanup niepowodzenie | **Wersja modelu: {0} błąd anulowania aktualizacji - czyszczenie endpointu nie powiodło się** |
| `inference.deployhist.modelUpgradeCancelFailed` | 아티팩트 업그레이드 취소 실패 | Artifact upgrade cancellation failed | Artefakt upgrade cancellation niepowodzenie | **Anulowanie aktualizacji artefaktu nie powiodło się** |
| `inference.deployhist.modelUpgradeCancelled` | 아티팩트 업그레이드 취소 | Artifact upgrade cancelled | Artefakt upgrade cancelled | **Aktualizacja artefaktu anulowana** |
| `inference.deployhist.modelUpgradeCompleteDetailed` | 아티팩트 업그레이드 완료: 버전 {0} / {1} / {2} | Artifact upgrade completed: version {0} / {1} / {2} | Artefakt upgrade ukończono: wersja {0} / {1} / {2} | **Aktualizacja artefaktu zakończona: wersja {0} / {1} / {2}** |
| `inference.deployhist.modelUpgradeCompleteVersion` | 아티팩트 업그레이드 완료: 버전 {0} | Artifact upgrade completed: version {0} | Artefakt upgrade ukończono: wersja {0} | **Aktualizacja artefaktu zakończona: wersja {0}** |
| `inference.deployhist.modelUpgradeFailVersion` | 모델 버전: {0} 업그레이드 실패. | Model version: {0} upgrade failed. | Model wersja: {0} upgrade niepowodzenie. | **Wersja modelu: {0} aktualizacja nie powiodła się.** |
| `inference.deployhist.modelUpgradeProdDeployComplete` | 아티팩트 업그레이드 운영 배포 완료. | Artifact upgrade production deployment completed. | Artefakt upgrade produkcyjne wdrożenie ukończono. | **Wdrożenie produkcyjne aktualizacji artefaktu zakończone.** |
| `inference.deployhist.modelUpgradeStartDetailed` | 아티팩트 업그레이드 시작: 버전 {0} / {1} / {2} | Artifact upgrade started: version {0} / {1} / {2} | Artefakt upgrade uruchomiono: wersja {0} / {1} / {2} | **Rozpoczęto aktualizację artefaktu: wersja {0} / {1} / {2}** |
| `inference.deployhist.serviceCreated` | 서비스 신규생성 | New service created | Nowe usługa utworzono | **Utworzono nową usługę** |
| `inference.deployhist.upgradeEndpointChangeFailed` | 업그레이드 실패: 엔드포인트 변경 실패 | Upgrade failed: endpoint change failed | Upgrade niepowodzenie: endpoint zmiana niepowodzenie | **Aktualizacja nie powiodła się: zmiana endpointu nie powiodła się** |
| `inference.environment.nodeselector.invalid` | 추론 환경 노드 셀렉터가 유효하지 않습니다. | Invalid inference environment node selector. | Invalid wnioskowanie środowisko węzeł selector. | **Nieprawidłowy selektor węzła środowiska wnioskowania.** |
| `inference.message.modelCopyUnavailable` | 아티팩트 복사를 수행할 수 없습니다. | Artifact copy cannot be performed. | Artefakt kopiuj nie może być performed. | **Nie można wykonać kopiowania artefaktu.** |
| `inference.runhist.artifactCopyAsyncComplete` | 아티팩트 복사(async)가 완료되었습니다. | The artifact copy (async) has been completed. | Artefakt kopiuj (async) został zakończony. | **Kopiowanie artefaktu (async) zostało zakończone.** |
| `inference.runhist.artifactCopyComplete` | 아티팩트 복사가 완료되었습니다. | The artifact copy has been completed. | Artefakt kopiuj został zakończony. | **Kopiowanie artefaktu zostało zakończone.** |
| `inference.runhist.deleteSecurityGroupRuleFailSimple` | Security Group Rule 삭제에 실패했습니다. | Failed to delete Security Group Rule. | Nie udało się usuń Security Grupa Rule. | **Nie udało się usunąć Security Group Rule.** |
| `inference.runhist.serviceCreateRequestHubApi` | HUB API에서 서비스 생성을 요청합니다. | Requesting the service creation from the HUB API. | Żądanie utworzenia usługi z poziomu interfejsu API HUB. | **Żądanie utworzenia usługi z HUB API.** |
| `inference.runhist.serviceForceStopRequestHubApi` | HUB API에서 서비스 강제정지를 요청합니다. | Requesting the service force stop from the HUB API. | Żądanie wymuszenia zatrzymania usługi z poziomu interfejsu API HUB. | **Żądanie wymuszonego zatrzymania usługi z HUB API.** |
| `inference.runhist.serviceResetRequestHubApi` | HUB API에서 서비스 복구를 요청합니다. | Requesting the service recovery from the HUB API. | Żądanie odzyskania usługi z poziomu interfejsu API HUB. | **Żądanie przywrócenia usługi z HUB API.** |
| `inference.runhist.serviceStartRequestHubApi` | HUB API에서 서비스 시작을 요청합니다. | Requesting the service start from the HUB API. | Żądanie usługi rozpoczyna się od interfejsu API HUB. | **Żądanie uruchomienia usługi z HUB API.** |
| `inference.runhist.serviceStopRequestHubApi` | HUB API에서 서비스 정지를 요청합니다. | Requesting the service stop from the HUB API. | Żądanie zatrzymania usługi z poziomu interfejsu API HUB. | **Żądanie zatrzymania usługi z HUB API.** |
| `inference.schedulinghist.batchCleanupException` | 추론스케줄 정리 배치 실행 중 Exception 발생 :: {0} | Exception occurred during inference schedule cleanup batch execution :: {0} | Wyjątek occurred podczas wnioskowanie czyszczenie harmonogramu partia wykonanie :: {0} | **Wystąpił wyjątek podczas zadania wsadowego czyszczenia harmonogramów wnioskowania :: {0}** |
| `inference.schedulinghist.batchCreateException` | 추론스케줄 생성 배치 실행 중 Exception 발생 :: {0} | Exception occurred during inference schedule creation batch execution :: {0} | Wyjątek occurred podczas wnioskowanie tworzenie harmonogramu partia wykonanie :: {0} | **Wystąpił wyjątek podczas zadania wsadowego tworzenia harmonogramów wnioskowania :: {0}** |
| `inference.schedulinghist.batchMonitorException` | 추론스케줄 k8s 상태 모니터링 배치 실행 중 Exception 발생 :: {0} | Exception occurred during inference schedule k8s status monitoring batch execution :: {0} | Wyjątek occurred podczas wnioskowanie harmonogram k8s monitorowanie statusu partia wykonanie :: {0} | **Wystąpił wyjątek podczas zadania wsadowego monitorowania statusu k8s harmonogramów wnioskowania :: {0}** |
| `llm.file.dataset` | 데이터셋 | Dataset | Zestaw danych | **Zbiór danych** |
| `llm.flow.async.deploy.failed` | Flow 배포에 실패했습니다. | Flow deployment failed. | Flow wdrożenie niepowodzenie. | **Wdrożenie Flow nie powiodło się.** |
| `llm.model.copyunavailable` | Base Model이 존재하지 않습니다 | Base Model Copy Unavailable | Base Model Kopiuj Unavailable | **Base Model nie istnieje** |
| `llm.model.existsinfermodeldeploy` | 배포된 아티팩트가 존재합니다. | Deployed artifact exists. | Deployed artefakt exists. | **Istnieje wdrożony artefakt.** |
| `llm.model.merge.importedmodel` | 모델 가져오기로 import한 모델은 머지할 수 없습니다. | Imported Models can not be merged. | Imported Models nie może być merged. | **Nie można scalić modeli zaimportowanych przez import modelu.** |
| `llm.ops.dataset.hash.already.exists` | 데이터셋의 해시가 이미 존재합니다. | Dataset hash already exists. | Zestaw danych hash already exists. | **Hash zbioru danych już istnieje.** |
| `llm.ops.eval.request.fail` | 평가 요청 실패했습니다 | Evaluation request failed. | Ocena żądanie niepowodzenie.. | **Żądanie oceny nie powiodło się.** |
| `llm.ops.infer.delete.fail.directory` | 아티팩트 디렉터리 삭제에 실패했습니다. | Artifact Directory delete failed. | Artefakt Katalog usuń niepowodzenie. | **Nie udało się usunąć katalogu artefaktu.** |
| `llm.ops.infer.delete.fail.volume` | 아티팩트 볼륨 삭제에 실패했습니다. | Artifact Volume Delete failed. | Artefakt Wolumin Usuń niepowodzenie. | **Nie udało się usunąć woluminu artefaktu.** |
| `llm.ops.infer.LLMINFPARAM_01_99` | Gunicorn 옵션 직접 설정 | Directly configure Gunicorn options | Directly configure Gunicorn opcje | **Bezpośrednia konfiguracja opcji Gunicorn** |
| `llm.ops.infer.LLMINFPARAM_02_6` | 프로메테우스 /metrics 수집 활성화 여부 (디폴트: true) | Enable Prometheus /metrics collection (default: true) | Włącz Prometheus /metrics kolekcja (default: true) | **Czy włączyć zbieranie Prometheus /metrics (domyślnie: true)** |
| `llm.ops.infer.LLMINFPARAM_04_12` | Hugging Face 모델 설정 커스터마이징 | Hugging Face model configuration customization | Hugging Face model konfiguracja customization | **Dostosowanie konfiguracji modelu Hugging Face** |
| `llm.ops.infer.LLMINFPARAM_04_2` | GPU 메모리 사용률 설정 | Set GPU memory usage ratio | Set GPU pamięć użycie ratio | **Współczynnik wykorzystania pamięci GPU** |
| `llm.ops.infer.LLMINFPARAM_04_99` | vLLM 기동 옵션 직접 설정 | Directly configure vLLM startup options | Directly configure vLLM startowe opcje | **Bezpośrednia konfiguracja opcji uruchomieniowych vLLM** |
| `llm.ops.infer.LLMINFPARAM_07_99` | TEI 기동 옵션 직접 설정 | Directly configure TEI startup options | Directly configure TEI startowe opcje | **Bezpośrednia konfiguracja opcji uruchomieniowych TEI** |
| `llm.ops.infer.LLMINFPARAM_08_2` | ElasticSearch 사용 여부 (true인 경우 환경변수를 통해 ID, PW, HOSTS 정보 설정) | Enable ElasticSearch (if true, set ID, PW, and HOSTS information via environment variables) | Włącz ElasticSearch (if true, set ID, PW, i HOSTS informacje via środowisko variables) | **Czy używać ElasticSearch (przy true ID, PW i HOSTS ustawiane są przez zmienne środowiskowe)** |
| `llm.ops.infer.LLMINFPARAM_09_1` | 업로드 최대 파일 크기 (MB) | Upload maximum file size (MB) | Prześlij maksymalna plik rozmiar (MB) | **Maksymalny rozmiar przesyłanego pliku (MB)** |
| `llm.ops.infer.LLMINFPARAM_09_5` | vLLM 요청 타임아웃(초) | vLLM request timeout (seconds) | vLLM żądanie limit czasu (seconds) | **Limit czasu żądania vLLM (sekundy)** |
| `llm.ops.infer.LLMINFPARAM_09_6` | Parser 앱 로그레벨 (디폴트: info) | Parser app log level (default: info) | Parser aplikacja log level (default: info) | **Poziom logowania aplikacji Parser (domyślnie: info)** |
| `llm.ops.infer.LLMINFPARAM_10_6` | Extraction 모델 - 비디오 입력 활성화 (디폴트: false) | Extraction model - enable video input (default: false) | Extraction model - włącz video wejście (default: false) | **Model Extraction - włączenie wejścia wideo (domyślnie: false)** |
| `llm.ops.infer.LLMINFPARAM_10_7` | Extraction 모델 - 기타 기동 옵션 설정 | Extraction model - additional startup option settings | Extraction model - additional startowe opcja ustawienia | **Model Extraction - dodatkowe opcje uruchomieniowe** |
| `llm.ops.infer.LLMINFPARAM_11_6` | Layout 모델 - 기타 기동 옵션 설정 | Layout model - additional startup option settings | Layout model - additional startowe opcja ustawienia | **Model Layout - dodatkowe opcje uruchomieniowe** |
| `llm.ops.infer.LLMINFPARAM_12_99` | Furiosa-LLM 기동 옵션 직접 설정 | Directly configure Furiosa-LLM startup options | Directly configure Furiosa-LLM startowe opcje | **Bezpośrednia konfiguracja opcji uruchomieniowych Furiosa-LLM** |
| `llm.ops.train.LLMHYPPARAM_02_12` | early stopping에서 고려하는 최소 모델 성능 지표 개선량  | Minimum model performance metric improvement considered by early stopping | Minimum model performance metryka improvement considered przez early stopping | **Minimalna poprawa metryki wydajności modelu uwzględniana przez early stopping** |
| `llm.ops.train.LLMHYPPARAM_03_4` | 평가 메트릭 | Evaluation Metric | Ocena Metryka | **Metryka oceny** |
| `mdm.119.dataSetClsf` | 데이터분류 | Dataset Classification | Zestaw danych Klasyfikacja | **Klasyfikacja danych** |
| `mdm.126.jobPipelineNm` | Job Pipeline 명 | Job Pipeline Name | Zadanie Pipeline Nazwa | **Nazwa Job Pipeline** |
| `mdm.2.dataSetNm` | 데이터셋 명 | DataSet Name | zestaw danych Nazwa | **Nazwa zbioru danych** |
| `mdm.34.modelNm` | 모델 명 | Model Name | Model Nazwa | **Nazwa modelu** |
| `mdm.37.analysisTp` | 분석유형 | Analysis Type | Analiza Typ | **Typ analizy** |
| `mdm.372.lblPublic` | 전체공개 | Public | Publiczne | **Publiczny** |
| `mdm.373.lblPrivate` | 개별공개 | Private | Prywatne | **Prywatny** |
| `mdm.38.analysisEnv` | 개발환경 | Development | Deweloperskie | **Środowisko deweloperskie** |
| `mdm.415.modelPublicYn` | 전체공개여부 | Public YN | Publiczne YN | **Publiczny (Y/N)** |
| `mdm.53.analysisTpDtl` | 분석유형상세 | Analysis Type Detail | Analiza Typ Szczegóły | **Szczegóły typu analizy** |
| `mdm.56.msgFailFileUp` | 파일 업로드 실패! | File upload failed! | Plik prześlij niepowodzenie! | **Przesyłanie pliku nie powiodło się!** |
| `msg.1002.passresetc` | 비밀번호 재설정 인증코드 | Password reset verification code | Hasło reset verification kod | **Kod weryfikacyjny resetowania hasła** |
| `msg.1003.loginpassd` | 로그인 비밀번호 | Login password | Login hasło | **Hasło logowania** |
| `msg.1033.commalexit` | 공통코드가 이미 존재합니다. | Common code already exists. Please check. | Wspólne kod already exists. Sprawdź. | **Kod ogólny już istnieje. Sprawdź.** |
| `msg.1050.duplicainfoex` | 중복된 정보가 있습니다. | Duplicated information exists. | Duplicated informacje exists. | **Istnieją zduplikowane informacje.** |
| `msg.1092.userVolumeValidation` | 사용자 볼륨을 확인하세요. 마운트가 허용되지 않는 directory입니다. | Check User Volume. System directories cannot be mounted. | Check Użytkownik Wolumin. System directories nie może być zamontowane. | **Sprawdź wolumin użytkownika. Nie można montować katalogów systemowych.** |
| `msg.1135.msgNullModelId` | 모델아이디를 입력하세요. | modelId is required | modelId jest wymagane | **modelId jest wymagany** |
| `msg.1136.msgNullModelVer` | 모델버전을 입력하세요. | modelVer is required | modelVer jest wymagane | **modelVer jest wymagany** |
| `msg.1137.msgNullProjectId` | 프로젝트 아이디를 입력하세요. | ProjectId is required | ProjectId jest wymagane | **ProjectId jest wymagany** |
| `msg.1138.msgNullClusterId` | 클러스터 아이디를 입력하세요. | ClusterId is required | ClusterId jest wymagane | **ClusterId jest wymagany** |
| `msg.1140.msgNullModelNm` | 모델이름을 입력하세요. | ModelNm is required | ModelNm jest wymagane | **ModelNm jest wymagany** |
| `msg.1142.msgNullArrSrcFileNm` | 개발 소스 파일을 입력하세요. | source is required | źródło jest wymagane | **source jest wymagany** |
| `msg.1143.msgNullPublicYn` | 단위모델 공개범위를 입력하세요. | publicYn is required | publicYn jest wymagane | **publicYn jest wymagany** |
| `msg.1145.msgInvalidAnalysisType` | 지원하지 않는 분석 유형 코드입니다. | Invalid analysis type code! | Invalid analiza typ kod! | **Nieprawidłowy kod typu analizy!** |
| `msg.1166.jsonParseError` | JSON 파싱에 실패했습니다 | Failed to parse JSON | Nie udało się parse JSON | **Nie udało się przetworzyć JSON** |
| `msg.659.failsav` | 저장에 실패하였습니다. | Failed to save. | Nie udało się zapisz. | **Zapis nie powiódł się.** |
| `spm.65.DeletedJob` | 삭제된 잡 | Deleted Job | Usunięto Zadanie | **Usunięty Job** |
| `train.label.reqtype` | 학습유형 | Train Type | Train Typ | **Typ trenowania** |
| `user.batch.log.delete.unused` | 장기 미사용자 삭제 : 대상 {0} / Keycloak성공 {1}/ Keycloak실패 {2} / Portal성공 {3} / Portal실패 {4} | Long-Term Inactive User Deletion : Target {0} / Keycloak Success {1} / Keycloak Failure {2} / Portal Success {3} / Portal Failure {4} | Long-Term Nieaktywne Użytkownik Usuwanie : Target {0} / Keycloak Sukces {1} / Keycloak Błąd {2} / Portal Sukces {3} / Portal Błąd {4} | **Usuwanie użytkowników nieaktywnych długoterminowo : cel {0} / Keycloak powodzenie {1} / Keycloak niepowodzenie {2} / Portal powodzenie {3} / Portal niepowodzenie {4}** |
| `user.batch.log.lock.unused.success` | 장기 미사용자 계정 잠금 성공: {0}건 잠금처리 | Long-Term Inactive User Account Lock Success: {0} Accounts Locked | Long-Term Nieaktywne Użytkownik Konto Lock Sukces: {0} Accounts Locked | **Blokada kont użytkowników nieaktywnych długoterminowo powiodła się: zablokowano {0} kont** |
| `user.batch.log.send.mail.success` | 메일발송 정상처리 | Email Sent Successfully | Email Sent Sukcesfully | **E-mail wysłany pomyślnie** |
| `user.batch.log.sync.keycloak` | Keycloak 사용자 정보 동기화 : 신규 {0} / 신규 실패 {1} / 수정 {2} / 수정 실패 {3} / 삭제 {4} / 삭제 실패 {5}  | Keycloak User Information Synchronization - New {0} / New Failed {1} / Updated {2} / Update Failed {3} / Deleted {4} / Delete Failed {5} | Keycloak Użytkownik Informacje Synchronization - Nowe {0} / Nowe Błąd {1} / Zaktualizowano {2} / Aktualizacja Błąd {3} / Usunięto {4} / Usuń Błąd {5} | **Synchronizacja informacji o użytkownikach Keycloak - nowi {0} / nowi nieudani {1} / zaktualizowani {2} / aktualizacje nieudane {3} / usunięci {4} / usunięcia nieudane {5}** |
| `user.batch.send.mail.env` | 개발환경 만료 예정 메일 처리 | Development Environment Expiration Notification Processing | Deweloperskie Środowisko Expiration Notification Przetwarzanie | **Przetwarzanie powiadomień o wygaśnięciu środowisk deweloperskich** |
| `user.batch.send.mail.unused` | 장기 미사용자 이메일 배치 ({0}일 /{1} 일 / {2}일) | Long-Term Inactive User Notification Email Batch ({0} days / {1} days / {2} days) | Long-Term Nieaktywne Użytkownik Notification Email Partia ({0} days / {1} days / {2} days) | **Zadanie wsadowe e-mail dla użytkowników nieaktywnych długoterminowo ({0} dni / {1} dni / {2} dni)** |
| `user.batch.send.privacymail` | 개인정보 이용내역 통지 이메일 배치 | Personal Data Usage Notification Email Batch | Personal Dane Użycie Notification Email Partia | **Zadanie wsadowe e-mail z informacją o wykorzystaniu danych osobowych** |
| `user.batch.stop.env` | 개발환경 정지 | Development Environment Suspension | Deweloperskie Środowisko Suspension | **Zatrzymanie środowisk deweloperskich** |
| `user.batch.sync.keycloak` | Keycloak 사용자 정보 동기화 | Keycloak User Information Synchronization | Keycloak Użytkownik Informacje Synchronization | **Synchronizacja informacji o użytkownikach Keycloak** |
| `vision.16.labeltype` | 라벨 유형 | Label Type | Etykieta Typ | **Typ etykiety** |
| `vision.label.labelBoxCoordInfo` | 라벨링 Box 좌표 정보 | Labeling Box Coordinate Information | Labeling Box Coordinate Informacje | **Informacje o współrzędnych Box etykietowania** |

## Lệnh UPDATE (619 dòng)

```sql
SET NAMES utf8mb4;

UPDATE tbl_dctnr_mgmt SET LABLE_NM = '[{0}][{1}] Żądany Job oceny zakończył się nieprawidłowo.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.autoeval.complete.exception' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = '[{0}][{1}] Żądany Job oceny zakończył się nieprawidłowo.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.autoeval.complete.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = '[{0}][{1}] Żądany Job oceny został zakończony.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.autoeval.complete.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = '[{0}][{1}] Żądany Job oceny został uruchomiony.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.autoeval.start.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wystąpił wyjątek podczas zadania wsadowego tworzenia harmonogramu :: {0}', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.batch.create.exception' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wystąpił wyjątek podczas zadania wsadowego tworzenia komunikatów powiadomień :: {0}', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.batch.run.exception.generate' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wystąpił błąd podczas zadania wsadowego monitorowania statusu K8s harmonogramu. ({0})', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.batch.run.exception.jobstatusmonitor' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wystąpił wyjątek podczas zadania wsadowego wysyłki powiadomień e-mail :: {0}', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.batch.run.exception.mail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wystąpił błąd podczas zadania wsadowego czyszczenia harmonogramów. ({0})', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.batch.run.exception.schedulecleanup' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wystąpił błąd podczas zadania wsadowego tworzenia harmonogramu. ({0})', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.batch.run.exception.schedulecreate' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wystąpił wyjątek podczas zadania wsadowego wysyłki powiadomień SMS :: {0}', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.batch.run.exception.sms' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wystąpił błąd podczas kopiowania katalogu wyników Job trenowania. ({0})', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.dataset.upload.exception.jobdir' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = '[{0}] {1}\nUsuwanie dokumentów w [{2}] {3} i jego podkategoriach zostało zakończone.\nRazem: {4}, powodzenie: {5}, niepowodzenie: {6}', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.documentstore.delete.success.category' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = '[{0}][{1}] Żądana ekstrakcja zbioru danych zakończyła się nieprawidłowo.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.dsextract.complete.exception' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = '[{0}][{1}] Żądana ekstrakcja zbioru danych została zakończona.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.dsextract.complete.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = '[{0}][{1}] Żądany Job generowania syntetycznego zbioru danych zakończył się nieprawidłowo.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.dsssynthesis.complete.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = '[{0}][{1}] Żądany Job generowania syntetycznego zbioru danych został zakończony.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.dsssynthesis.complete.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = '[{0}][{1}] Żądany Job generowania syntetycznego zbioru danych został uruchomiony.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.dsssynthesis.start.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = '[{0}][{1}] Żądane przesyłanie zbioru danych zakończyło się nieprawidłowo.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.dsuploadfilter.complete.exception' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = '[{0}][{1}] Żądane przesyłanie zbioru danych zakończyło się nieprawidłowo.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.dsuploadfilter.complete.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = '[{0}][{1}] Żądane przesyłanie zbioru danych zostało zakończone.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.dsuploadfilter.complete.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = '[{0}][{1}] Żądany Job rejestracji modelu Foundation zakończył się nieprawidłowo.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.fdmodelreg.complete.exception' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = '[{0}][{1}] Żądany Job rejestracji modelu Foundation zakończył się nieprawidłowo.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.fdmodelreg.complete.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = '[{0}][{1}] Żądany Job rejestracji modelu Foundation został zakończony.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.fdmodelreg.complete.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = '[{0}][{1}] Żądany Job rejestracji modelu Foundation został uruchomiony.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.fdmodelreg.start.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = '[{0}][{1}] Potwierdzenie modelu Fine-Tuned{2} zostało zakończone.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.ftmodelreg.complete.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = '[{0}][{1}] Ocena Human została zakończona', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.humaneval.complete.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = '[{0}][{1}] Żądany Job trenowania modelu zakończył się nieprawidłowo.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.modeltrain.complete.exception' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = '[{0}][{1}] Żądany Job trenowania modelu zakończył się nieprawidłowo.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.modeltrain.complete.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = '[{0}][{1}] Żądany Job trenowania modelu został zakończony.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.modeltrain.complete.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = '[{0}][{1}] Żądany Job trenowania modelu został uruchomiony.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.modeltrain.start.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nie udało się utworzyć katalogu NAS projektu :: {0}', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.project.create.exception' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nie udało się utworzyć obiektu k8s projektu :: {0}', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.project.create.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Usunięcie projektu nie powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.project.delete.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = '[{0}] {1} / Projekt : [{2}] {3} / Klaster : [{4}] {5}', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.resource.detect.alert' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = '[{0}][{1}] Rejestracja modelu{2} przez Custom Tuning została zakończona.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.traindevatft.complete.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = '[Batch] Wszystkie zasoby klastra K8S związane z harmonogramami zostały usunięte.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.training.batch.resource.delete.completed' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Modele kandydujące zostały wybrane automatycznie.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.training.candidate.select.completed' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nie udało się wybrać modeli kandydujących.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.training.candidate.select.failed' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = '[04] Żądanie utworzenia harmonogramu powiodło się.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.training.create.request.completed' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = '[03] Żądanie utworzenia harmonogramu nie powiodło się: {0}', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.training.create.request.failed' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Rozpoczęto tworzenie harmonogramu.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.training.create.started' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = '[13] Wykonanie harmonogramu nie powiodło się.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.training.execute.failed' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = '[13] Wykonanie Job nie powiodło się.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.training.job.execute.failed' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = '[13] Wykonanie Job nie powiodło się. - {0}', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.training.job.execute.failed.detail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Automatyczna aktualizacja modelu nie powiodła się: {0}', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.training.model.auto.upgrade.failed' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nie udało się usunąć zasobów związanych z harmonogramem. - {0}', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.training.resource.delete.failed' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Udostępnienie Agent powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.agent.share.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Żądanie uruchomienia Agent', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.agent.start.request' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Żądanie zatrzymania Agent', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.agent.stop.request' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Błąd Auto Evaluation', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.autoeval.complete.exception' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Niepowodzenie Auto Evaluation', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.autoeval.complete.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Powodzenie Auto Evaluation', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.autoeval.complete.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Uruchomiono Auto Evaluation', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.autoeval.start.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Błąd zadania wsadowego monitorowania statusu harmonogramów', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.batch.run.exception.jobstatusmonitor' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Błąd zadania wsadowego czyszczenia harmonogramów', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.batch.run.exception.schedulecleanup' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Błąd zadania wsadowego tworzenia harmonogramów', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.batch.run.exception.schedulecreate' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Błąd duplikowania zbioru danych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.dataset.copy.exception' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Błąd kopiowania danych z zewnętrznego NAS', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.dataset.copy.exception.extnas' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Błąd tworzenia woluminu zbioru danych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.dataset.create.exception' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Tworzenie woluminu zbioru danych nie powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.dataset.create.fail.k8svolume' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Tworzenie katalogu NAS zbioru danych nie powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.dataset.create.fail.nasdir' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Błąd usuwania woluminu zbioru danych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.dataset.delete.exception' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Usuwanie woluminu zbioru danych nie powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.dataset.delete.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Błąd kopiowania wyników trenowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.dataset.upload.exception.jobdir' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Błąd przesyłania pliku zbioru danych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.dataset.upload.exception.localfile' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Błąd kopiowania plików NAS', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.dataset.upload.exception.nasfile' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Błąd zbierania dokumentów', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.documentstore.collection.exception' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Usuwanie dokumentów nie powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.documentstore.delete.exception' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Usuwanie kategorii nie powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.documentstore.delete.exception.category' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Usuwanie dokumentów zakończone', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.documentstore.delete.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Usuwanie kategorii zakończone', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.documentstore.delete.success.category' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wynik pobierania dokumentów', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.documentstore.download.alert' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Pobieranie dokumentów nie powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.documentstore.download.exception' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Pobieranie dokumentów zakończone', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.documentstore.download.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Błąd ekstrakcji zbioru danych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.dsextract.complete.exception' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Ekstrakcja zbioru danych zakończona', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.dsextract.complete.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Generowanie syntetycznego zbioru danych nie powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.dsssynthesis.complete.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Generowanie syntetycznego zbioru danych zakończone', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.dsssynthesis.complete.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Rozpoczęto generowanie syntetycznego zbioru danych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.dsssynthesis.start.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Błąd przesyłania zbioru danych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.dsuploadfilter.complete.exception' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Przesyłanie zbioru danych nie powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.dsuploadfilter.complete.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Przesyłanie zbioru danych zakończone', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.dsuploadfilter.complete.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Błąd rejestracji modelu Foundation', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.fdmodelreg.complete.exception' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Rejestracja modelu Foundation nie powiodła się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.fdmodelreg.complete.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Rejestracja modelu Foundation zakończona', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.fdmodelreg.complete.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Błąd duplikowania modelu Foundation', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.fdmodelreg.duplication.exception' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Duplikowanie modelu Foundation zakończone', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.fdmodelreg.duplication.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Rozpoczęto rejestrację modelu Foundation', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.fdmodelreg.start.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Błąd potwierdzenia modelu Fine-Tuned', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.ftmodelreg.complete.exception' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Potwierdzenie modelu Fine-Tuned nie powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.ftmodelreg.complete.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Potwierdzenie modelu Fine-Tuned zakończone', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.ftmodelreg.complete.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Błąd duplikowania modelu Fine-Tuned', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.ftmodelreg.duplication.exception' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Duplikowanie modelu Fine-Tuned zakończone', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.ftmodelreg.duplication.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Ocena Human zakończona pomyślnie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.humaneval.complete.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Rejestracja oceniającego Human powiodła się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.humaneval.taskreg.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Błąd trenowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.modeltrain.complete.exception' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Trenowanie nie powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.modeltrain.complete.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Trenowanie zakończone', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.modeltrain.complete.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Rozpoczęto trenowanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.modeltrain.start.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wynik pobierania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.pipeline.download.alert' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Pobieranie nie powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.pipeline.download.exception' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Pobieranie parsowania/chunkingu nie powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.pipeline.download.exception.parsingchunking' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Pobieranie powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.pipeline.download.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Pobieranie parsowania/chunkingu powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.pipeline.download.success.parsingchunking' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Błąd pipeline', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.pipeline.run.exception' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Pipeline uruchomiony', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.pipeline.start.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Pipeline zatrzymany', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.pipeline.stop.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Pipeline zakończony', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.pipeline.terminate.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Zmiana grupy węzłów', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.project.update.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Udostępnienie promptu powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.prompt.share.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Tworzenie usługi nie powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.servicegateway.create.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Tworzenie usługi powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.servicegateway.create.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Usuwanie usługi nie powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.servicegateway.delete.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Usuwanie usługi powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.servicegateway.delete.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Rejestracja w Hub zakończona', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.servicegateway.prodready.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Przywracanie usługi nie powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.servicegateway.reset.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Przywracanie usługi powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.servicegateway.reset.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wycofanie nie powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.servicegateway.rollback.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wycofanie zakończone', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.servicegateway.rollback.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Uruchomienie usługi nie powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.servicegateway.start.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Uruchomienie usługi powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.servicegateway.start.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Zatrzymanie usługi nie powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.servicegateway.stop.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Zatrzymanie usługi powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.servicegateway.stop.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Zmiana usługi nie powiodła się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.servicegateway.update.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Zmiana usługi powiodła się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.servicegateway.update.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Aktualizacja nie powiodła się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.servicegateway.upgrade.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Aktualizacja zakończona', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.servicegateway.upgrade.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Tworzenie usługi nie powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.serving.create.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Tworzenie usługi powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.serving.create.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Usuwanie usługi nie powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.serving.delete.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Usuwanie usługi powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.serving.delete.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Rejestracja w Hub zakończona', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.serving.prodready.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Przywracanie usługi nie powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.serving.reset.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Przywracanie usługi powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.serving.reset.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wycofanie nie powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.serving.rollback.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wycofanie zakończone', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.serving.rollback.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Uruchomienie usługi nie powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.serving.start.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Uruchomienie usługi powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.serving.start.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Zatrzymanie usługi nie powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.serving.stop.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Zatrzymanie usługi powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.serving.stop.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Zmiana usługi nie powiodła się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.serving.update.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Zmiana usługi powiodła się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.serving.update.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Aktualizacja nie powiodła się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.serving.upgrade.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Aktualizacja zakończona', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.serving.upgrade.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Powiadomienie o zmianie statusu usługi', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.servingstatus.change.alert' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Sprawdzenie statusu usługi nie powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.servingstatus.checkfail.alert' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Tworzenie usługi nie powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.stageserving.create.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Tworzenie usługi powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.stageserving.create.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Usuwanie usługi nie powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.stageserving.delete.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Usuwanie usługi powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.stageserving.delete.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Rejestracja w Hub zakończona', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.stageserving.prodready.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Przywracanie usługi nie powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.stageserving.reset.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Przywracanie usługi powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.stageserving.reset.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wycofanie nie powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.stageserving.rollback.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wycofanie zakończone', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.stageserving.rollback.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Uruchomienie usługi nie powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.stageserving.start.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Uruchomienie usługi powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.stageserving.start.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Zatrzymanie usługi nie powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.stageserving.stop.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Zatrzymanie usługi powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.stageserving.stop.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Zmiana usługi nie powiodła się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.stageserving.update.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Zmiana usługi powiodła się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.stageserving.update.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Aktualizacja nie powiodła się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.stageserving.upgrade.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Aktualizacja zakończona', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.stageserving.upgrade.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Tworzenie usługi nie powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.testserving.create.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Tworzenie usługi powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.testserving.create.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Usuwanie usługi nie powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.testserving.delete.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Usuwanie usługi powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.testserving.delete.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Rejestracja w Hub zakończona', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.testserving.prodready.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Przywracanie usługi nie powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.testserving.reset.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Przywracanie usługi powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.testserving.reset.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wycofanie nie powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.testserving.rollback.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wycofanie zakończone', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.testserving.rollback.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Uruchomienie usługi nie powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.testserving.start.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Uruchomienie usługi powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.testserving.start.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Zatrzymanie usługi nie powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.testserving.stop.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Zatrzymanie usługi powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.testserving.stop.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Zmiana usługi nie powiodła się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.testserving.update.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Zmiana usługi powiodła się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.testserving.update.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Aktualizacja nie powiodła się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.testserving.upgrade.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Aktualizacja zakończona', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.testserving.upgrade.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Błąd rejestracji modelu Custom Lab', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.traindevatft.complete.exception' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Rejestracja modelu Custom Lab nie powiodła się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.traindevatft.complete.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Rejestracja modelu Custom Lab zakończona', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.traindevatft.complete.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Tworzenie środowiska Custom Lab nie powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.traindevenv.create.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Tworzenie środowiska Custom Lab powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.traindevenv.create.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Usuwanie środowiska Custom Lab nie powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.traindevenv.delete.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Usuwanie środowiska Custom Lab powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.traindevenv.delete.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wymuszone zatrzymanie środowiska Custom Lab nie powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.traindevenv.force_stop.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wymuszone zatrzymanie środowiska Custom Lab powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.traindevenv.force_stop.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Ponowne uruchomienie środowiska Custom Lab nie powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.traindevenv.reset.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Ponowne uruchomienie środowiska Custom Lab powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.traindevenv.reset.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Zapisanie środowiska Custom Lab nie powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.traindevenv.save.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Zapisanie środowiska Custom Lab powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.traindevenv.save.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Uruchomienie środowiska Custom Lab nie powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.traindevenv.start.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Uruchomienie środowiska Custom Lab powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.traindevenv.start.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Zatrzymanie środowiska Custom Lab nie powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.traindevenv.stop.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Zatrzymanie środowiska Custom Lab powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.traindevenv.stop.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Zmiana środowiska Custom Lab nie powiodła się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.traindevenv.update.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Zmiana środowiska Custom Lab powiodła się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.traindevenv.update.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Błąd tworzenia harmonogramu trenowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.training.create.exception' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Tworzenie harmonogramu trenowania nie powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.training.create.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Tworzenie harmonogramu trenowania zakończone', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.training.create.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Błąd usuwania harmonogramu trenowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.training.delete.exception.schedule' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Usuwanie harmonogramu trenowania nie powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.training.delete.fail.schedule' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Usuwanie trenowania zakończone', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.training.delete.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Usuwanie harmonogramu trenowania zakończone', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.training.delete.success.schedule' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Rejestracja trenowania zakończona', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.training.insert.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wykonanie harmonogramu nie powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.training.run.alert.saveresult' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wykonanie harmonogramu nie powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.training.run.fail.jobstatus' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wykonanie harmonogramu zakończone', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.training.run.success.jobstatus' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wykonanie harmonogramu zakończone', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.training.run.success.saveresult' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Błąd zatrzymania harmonogramu trenowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.training.stop.exception' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Zatrzymanie harmonogramu trenowania nie powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.training.stop.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Zatrzymanie harmonogramu trenowania zakończone', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.training.stop.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Modyfikacja trenowania zakończona', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.training.update.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Błąd aktualizacji harmonogramu trenowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.training.upgrade.exception' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Aktualizacja harmonogramu trenowania nie powiodła się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.training.upgrade.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Aktualizacja harmonogramu trenowania zakończona', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.title.training.upgrade.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nieprawidłowy selektor węzła środowiska deweloperskiego.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'analysis.environment.nodeselector.invalid' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Właściciel (liczba członków)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'analysis.search.ownerwithmemcnt' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nazwa kategorii', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'anl.242.catNm' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Publiczny (Y/N)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'anl.70.pubstat' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = '{0} nie może być datą z przeszłości', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.admin.dateNotInPast' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nie udało się odczytać konfiguracji bramy.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.admin.failReadGatewayConfig' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Długość nazwy nie może przekraczać 64 znaków.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.admin.maxlengthfieldmenunm' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Przekroczono maksymalny rozmiar przesyłanego pliku.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.admin.maxuploadsizeexceeded' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Klucz etykiety musi zaczynać się od [awx.]', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.admin.nodelabelprefixinvalid' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Obraz artefaktu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.artifact.label.artifactimage' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Asynchroniczne kopiowanie plików modelu nie powiodło się.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.artifact.update.fail.copyfile.async' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Kopiowanie plików modelu nie powiodło się.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.artifact.update.fail.copyfile.sync' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Aktualizacja artefaktu w DB nie powiodła się.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.artifact.update.fail.db' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Tworzenie katalogu artefaktu nie powiodło się.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.artifact.update.fail.dir' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Żądanie utworzenia środowiska analitycznego nie powiodło się.([{0}])', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.builder.analysis.environment.create.call.failed' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Żądanie utworzenia środowiska analitycznego powiodło się.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.builder.analysis.environment.create.call.succeeded' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Tworzenie folderu nie powiodło się.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.builder.analysis.environment.create.folder.failed' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Żądanie usunięcia środowiska analitycznego nie powiodło się.([{0}])', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.builder.analysis.environment.delete.batch.call.failed' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Żądanie usunięcia środowiska analitycznego nie powiodło się.([{0}])', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.builder.analysis.environment.delete.call.failed' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Żądanie usunięcia środowiska analitycznego powiodło się.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.builder.analysis.environment.delete.call.succeeded' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Obraz środowiska analitycznego został zmieniony.([{0}])', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.builder.analysis.environment.image.changed' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Harmonogram rezerwacji środowiska analitycznego został zmieniony.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.builder.analysis.environment.reserve.schedule.changed' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nie udało się usunąć Security Group Rule.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.builder.analysis.environment.security.delete.failed.simple' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Żądanie uruchomienia środowiska analitycznego nie powiodło się.([{0}])', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.builder.analysis.environment.start.call.failed' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Żądanie uruchomienia środowiska analitycznego powiodło się.([{0}])', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.builder.analysis.environment.start.call.succeeded' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Aktualizacja Quota, zbioru danych i woluminu nie powiodła się. [{0}]', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.builder.analysis.environment.start.resource.update.failed' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Odświeżenie ścieżki dostępu nie powiodło się. [{0}]', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.builder.analysis.environment.start.route.refresh.failed' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Żądanie zatrzymania środowiska analitycznego nie powiodło się.([{0}])', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.builder.analysis.environment.stop.call.failed' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Żądanie zatrzymania środowiska analitycznego powiodło się.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.builder.analysis.environment.stop.call.succeeded' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wystąpił błąd podczas pobierania dziennych statystyk pomiaru.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.builder.metering.daily.stats.download.error' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wystąpił błąd podczas pobierania statystyk pomiaru.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.builder.metering.stats.download.error' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Kopiowanie zakończone.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.foundation.dataset.copy.completed' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Kopiowanie nie powiodło się. ({0})', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.foundation.dataset.copy.failed' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Żądanie kopiowania powiodło się.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.foundation.dataset.copy.requested' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Żądanie utworzenia snapshotu powiodło się.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.foundation.dataset.snapshot.copy.requested' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Usuwanie nie powiodło się: {0}', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.foundation.dataset.upload.file.delete.failed' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Kopiowanie zakończone.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.foundation.file.copy.completed' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Kopiowanie nie powiodło się. ({0}) ({1})', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.foundation.file.copy.failed' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Żądanie kopiowania powiodło się.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.foundation.file.copy.requested' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Bieżący obraz został zapisany.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.foundation.imgsave.complete' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Obraz niestandardowy ({0}) został zapisany.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.foundation.imgsave.custom.complete' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Uwierzytelnianie w rejestrze nie powiodło się.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.foundation.imgsave.err.auth' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wystąpił błąd podczas synchronizacji ConfigMap.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.agentgateway.error.configMap.sync' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nie można usunąć aktywnego vMCP.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.agentgateway.error.vmcp.undeletable' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nie udało się zserializować danych ConfigMap.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.cfgmap.serialize.err' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nie udało się pobrać listy zasobów ze Studio API.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.endpoint.error.006' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nie udało się pobrać szczegółów zasobu ze Studio API.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.endpoint.error.007' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nie udało się odszyfrować informacji o modelu LLM.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.endpoint.error.011' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Brak informacji o modelu LLM.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.endpoint.error.012' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nieobsługiwany kod typu.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.endpoint.error.015' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nie udało się utworzyć endpointu usługi LLM.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.endpoint.error.019' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Usługa nie jest w stanie umożliwiającym wdrożenie.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.extapi.service.error.deploy' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Usługa nie jest w stanie umożliwiającym wymuszone zatrzymanie.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.extapi.service.error.forcestop' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Żądana usługa nie istnieje w HUB.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.extapi.service.error.notfound' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Usługa nie jest w stanie umożliwiającym przywrócenie.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.extapi.service.error.reset' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Usługa nie jest w stanie umożliwiającym uruchomienie.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.extapi.service.error.start' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Usługa nie jest w stanie umożliwiającym zatrzymanie.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.extapi.service.error.stop' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Opis Agent', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.gallery.excel.agent.desc' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nazwa Agent', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.gallery.excel.agent.name' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Typ Agent', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.gallery.excel.agent.type' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wersja Agent', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.gallery.excel.agent.ver' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Status zatwierdzenia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.gallery.excel.common.approvalStatus' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Zakres dostępu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.gallery.excel.common.public' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Data rejestracji', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.gallery.excel.common.regdate' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Opis MCP', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.gallery.excel.mcp.desc' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nazwa MCP', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.gallery.excel.mcp.name' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Typ MCP', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.gallery.excel.mcp.type' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wersja MCP', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.gallery.excel.mcp.ver' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nazwa modelu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.gallery.excel.model.name' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Typ modelu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.gallery.excel.model.type' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wersja modelu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.gallery.excel.model.ver' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nazwa Router', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.gallery.excel.router.name' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Typ Router', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.gallery.excel.router.type' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wersja Router', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.gallery.excel.router.ver' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Opis App', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.gallery.excel.toolkit.desc' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nazwa App', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.gallery.excel.toolkit.name' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Typ App', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.gallery.excel.toolkit.type' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wersja App', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.gallery.excel.toolkit.ver' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nie udało się pobrać narzędzi.
Błąd : {0}', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.gallery.mcp.connectToolFailed' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nie znaleziono Remote MCP.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.gallery.mcp.err.001' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wartość {0} jest nieprawidłowa.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.gallery.mcp.err.003' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'toolNm w toolList musi być unikalny.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.gallery.mcp.err.010' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nie można usunąć Remote MCP zarejestrowanego w Studio Tools.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.gallery.mcp.err.020' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Uprawnienie dostępu jest wymagane.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.acl.err.002' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'useYn musi mieć wartość Y lub N.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.externalai.access.err.invalidUseYn' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Kod organizacji', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.externalai.raw.col.orgCd' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Ścieżka organizacji', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.externalai.raw.col.orgPath' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Tokeny wejściowe', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.externalai.raw.col.tokenInput' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Tokeny wyjściowe', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.externalai.raw.col.tokenOutput' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Data użycia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.externalai.raw.col.usageDatetime' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'orgAggLevel musi mieć wartość od 1 do 5.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.externalai.usage.err.invalidOrgAggLevel' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'targetLevel musi mieć wartość od 1 do 5.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.externalai.usage.err.invalidTargetLevel' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wystąpił błąd podczas odpytywania Grafana Prometheus.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.grafana.err.prometheus' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wystąpił błąd podczas pobierania wartości tagów Grafana Tempo.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.grafana.err.tagValues' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wystąpił błąd podczas pobierania szczegółów Grafana Trace.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.grafana.err.traceDetail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wystąpił błąd podczas wyszukiwania Grafana Trace.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.grafana.err.traceSearch' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wystąpił błąd podczas pobierania dziennego zestawienia według środowiska.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.err.byEnvDailyTable' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wystąpił błąd podczas pobierania szczegółowego zestawienia według środowiska.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.err.byEnvTable' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wystąpił błąd podczas pobierania dziennego zestawienia według modelu.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.err.byModelDailyTable' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wystąpił błąd podczas pobierania szczegółowego zestawienia według modelu.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.err.byModelTable' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wystąpił błąd podczas pobierania dziennego zestawienia według projektu.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.err.byProjectDailyTable' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wystąpił błąd podczas pobierania szczegółowego zestawienia według projektu.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.err.byProjectTable' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wystąpił błąd podczas pobierania pliku Excel szczegółowego zestawienia według środowiska.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.err.downloadByEnvTableExcel' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wystąpił błąd podczas pobierania pliku Excel szczegółowego zestawienia według modelu.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.err.downloadByModelTableExcel' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wystąpił błąd podczas pobierania pliku Excel szczegółowego zestawienia według projektu.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.err.downloadByProjectTableExcel' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wystąpił błąd podczas pobierania pliku Excel listy pomiarów.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.err.downloadListExcel' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wystąpił błąd podczas pobierania pliku Excel listy pomiarów Studio.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.err.downloadStudioListExcel' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wystąpił błąd podczas pobierania pliku Excel zestawienia Studio.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.err.downloadStudioTableExcel' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wystąpił błąd podczas pobierania zużycia tokenów Studio według modelu.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.err.studioByModel' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wystąpił błąd podczas pobierania zestawienia Studio według modelu.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.err.studioByModelTable' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wystąpił błąd podczas pobierania zużycia tokenów Studio według zasobu.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.err.studioByResource' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wystąpił błąd podczas pobierania udziału zużycia tokenów Studio według callSource.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.err.studioCallSource' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wystąpił błąd podczas pobierania historii zużycia tokenów Studio.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.err.studioHistory' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wystąpił błąd podczas pobierania podsumowania zużycia tokenów według środowiska.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.err.tokenUsageByEnvSummary' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wystąpił błąd podczas pobierania podsumowania zużycia tokenów według platformy.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.err.tokenUsageByPlatformSummary' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wystąpił błąd podczas pobierania podsumowania zużycia tokenów według projektu.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.err.tokenUsageByProjectSummary' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wystąpił błąd podczas pobierania historii zużycia tokenów.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.err.tokenUsageHistory' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wystąpił błąd podczas pobierania łącznego zużycia tokenów.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.err.totalTokenUsage' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nazwa agenta', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.header.agentName' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Śr. tokenów / żądanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.header.avgTokensPerRequest' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'ID poświadczenia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.header.credentialId' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nazwa poświadczenia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.header.credentialName' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'ID użytkownika', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.header.endUserId' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nazwa użytkownika', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.header.endUserName' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'ID środowiska', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.header.envId' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nazwa środowiska', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.header.envName' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Typ środowiska', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.header.envType' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Stosunek tokenów wewn./zewn.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.header.externalCallRatio' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nazwa Flow', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.header.flowName' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Tokeny wejściowe', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.header.inputTokens' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nazwa modelu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.header.modelName' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Typ modelu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.header.modelType' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Tokeny wyjściowe', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.header.outputTokens' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'ID twórcy', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.header.ownerId' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nazwa twórcy', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.header.ownerName' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'ID projektu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.header.projectId' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'ID projektów', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.header.projectIds' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nazwa projektu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.header.projectName' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nazwy projektów', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.header.projectNames' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Liczba żądań', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.header.requestCount' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'ID zasobu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.header.resourceId' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nazwa zasobu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.header.resourceName' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'ID właściciela', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.header.resourceOwnerId' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nazwa właściciela', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.header.resourceOwnerName' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Typ zasobu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.header.resourceType' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nazwa usługi', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.header.serviceNm' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nazwa Studio', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.header.studioName' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Łącznie tokenów', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.header.totalTokens' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Zużycie tokenów wg środowiska', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.sheet.byEnv' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Zużycie tokenów wg modelu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.sheet.byModel' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Zużycie tokenów wg projektu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.sheet.byProject' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Dane surowe pomiaru', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.sheet.list' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Dane surowe pomiaru Studio', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.sheet.studioList' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Zestawienie pomiaru Studio', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.sheet.studioTable' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Źródło wywołania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.summary.callSourceFilter' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Poświadczenie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.summary.credentialIdFilter' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Filtr nazwy środowiska', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.summary.envNameFilter' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Typ środowiska', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.summary.envTypeFilter' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nazwa modelu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.summary.modelNameFilter' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Typ modelu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.summary.modelType' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Typ modelu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.summary.modelTypeFilter' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Typ zasobu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.summary.resourceTypeFilter' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wykorzystanie CPU', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metric.label.cpu' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Czas powyżej progu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metric.label.durationAboveThreshold' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Opóźnienie żądania E2E', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metric.label.e2e' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Współczynnik błędów', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metric.label.errorRate' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wykorzystanie GPU', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metric.label.gpu' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Tokeny wejściowe', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metric.label.inputTokens' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Stosunek wejścia/wyjścia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metric.label.ioRatio' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wykorzystanie pamięci', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metric.label.memory' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Tokeny wyjściowe', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metric.label.outputTokens' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Czas odpowiedzi P50', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metric.label.p50' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Czas odpowiedzi P95', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metric.label.p95' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Czas odpowiedzi P99', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metric.label.p99' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Łączna liczba żądań', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metric.label.requestCount' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Łącznie tokenów', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metric.label.tokenUsage' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Jednostka duration jest nieprawidłowa.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.performance.err.durationUnitInvalid' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wystąpił błąd podczas pobierania bieżących metryk wydajności.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.performance.err.instantMetrics' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Format window jest nieprawidłowy. Przykład: 5m, 1h, 24h', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.performance.err.windowInvalid' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wystąpił błąd podczas wywoływania wyszukiwania użytkowników Studio.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.studio.err.userSearch' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wystąpił błąd podczas wyszukiwania Grafana Dashboard.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.trace.err.dashboardSearch' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wystąpił błąd podczas pobierania szczegółów Trace.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.trace.err.detail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wystąpił błąd podczas pobierania Trace.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.trace.err.list' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wystąpił błąd podczas pobierania listy nazw usług.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.trace.err.serviceNames' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wystąpił błąd podczas pobierania listy nazw spanów.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.trace.err.spanNames' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nieprawidłowe żądanie.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.publicatft.invalidreq' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'ID klastra jest wymagane.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.source.clusterid.req' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wdrożenie - kopiowanie klastra', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.kl.chunker.process.copy' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wdrożenie - weryfikacja/test', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.kl.chunker.process.copyTest' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nowe - konfiguracja środowiska', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.kl.chunker.process.create' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nowe - wdrożenie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.kl.chunker.process.deploy' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Modyfikacja programu - konfiguracja środowiska', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.kl.chunker.process.modifyCreate' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Modyfikacja programu - wdrożenie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.kl.chunker.process.modifyDeploy' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nowe - weryfikacja/test', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.kl.chunker.process.test' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wdrożenie - kopiowanie klastra', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.kl.parser.process.copy' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wdrożenie - weryfikacja/test', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.kl.parser.process.copyTest' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nowe - konfiguracja środowiska', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.kl.parser.process.create' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nowe - wdrożenie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.kl.parser.process.deploy' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Modyfikacja programu - konfiguracja środowiska', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.kl.parser.process.modifyCreate' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Modyfikacja programu - wdrożenie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.kl.parser.process.modifyDeploy' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nowe - weryfikacja/test', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.kl.parser.process.test' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Ponowienie kroku usuwania zostało zakończone.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.kl.project.hist.retryDone' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = '{0} zostało zakończone.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.kl.project.hist.stepDone' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Usuwanie środowiska analitycznego', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.kl.project.step.analysisEnvironmentDelete' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Zakończono', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.kl.project.step.complete' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Usuwanie metadanych (Collector)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.kl.project.step.metaDataCollectorDelete' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Usuwanie metadanych (Portal)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.kl.project.step.metaDataPortalDelete' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Usuwanie danych zewnętrznych OBS', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.kl.project.step.obsStorageInterfaceDelete' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Usuwanie danych wewnętrznych OBS', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.kl.project.step.obsStorageInternalDelete' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Usuwanie projektu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.kl.project.step.projectDelete' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Weryfikacja projektu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.kl.project.step.projectVerify' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Usuwanie wewnętrznego zbioru danych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.kl.project.step.stagingDatasetDelete' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Usuwanie danych treningowych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.kl.project.step.trainDatasetDelete' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Usuwanie zewnętrznego zbioru danych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.kl.project.step.uploadDatasetDelete' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Usuwanie danych Vector', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.kl.project.step.vectorDataDelete' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wystąpił błąd podczas zapisywania ustawień widżetów.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.kl.widgetsave' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Artefakt modelu Fine-tuned musi zawierać model jednostkowy.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.refiner.artifact.update.fail.nounitmodel' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Brak informacji o modelach składowych.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.refiner.basemodel.submodel.notfound' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Typ danych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'big.248.datatype' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nie udało się przesłać plików lokalnych modelu jednostkowego', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'builder.unitmodel.localfile.upload.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Status przetwarzania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.163.processttus' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wersja modelu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.370.modelvel' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Kod kraju', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.747.countrycd' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Strefa czasowa', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.753.timezone' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Dział rozliczeniowy', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.765.billdept' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Pomyślnie usunięto.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'common.message.deleteSuccess' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Pomyślnie przetworzono.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'common.message.processSuccess' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Pomyślnie zapisano.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'common.message.saveSuccess' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'SAU: stosowane uprawnienia SAU. CAU: stosowane uprawnienia SAU, CAU. GU: stosowane wszystkie uprawnienia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'configdesc.auth.ipband.userauthlevel' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Limit czasu połączenia przy tworzeniu Http Client w Portalu (sek.)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'configdesc.connection.connect.timeout' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Czas utrzymywania bezczynnego połączenia (keep-alive) przy tworzeniu Http Client w Portalu (sek.)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'configdesc.connection.keep.alive.duration' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Maksymalna liczba bezczynnych połączeń przy tworzeniu Http Client w Portalu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'configdesc.connection.pool.max.idle' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Limit czasu oczekiwania na odpowiedź przy tworzeniu Http Client w Portalu (sek.)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'configdesc.connection.read.timeout' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Limit czasu wysyłania żądania przy tworzeniu Http Client w Portalu (sek.)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'configdesc.connection.write.timeout' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Adres e-mail nadawcy', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'configdesc.email.from.address' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'true: pobieranie w jupyterlab wyłączone, false: pobieranie włączone', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'configdesc.jupyter.download.disable' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'true: przesyłanie w jupyterlab wyłączone, false: przesyłanie włączone', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'configdesc.jupyter.upload.disable' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Czy synchronizować użytkowników Keycloak (pull)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'configdesc.keycloak.syncUser.pull.useYn' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Czy używać SLO (link-login)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'configdesc.linklogin.use.default' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Czy włączyć rejestrację Quartz Job (Y/N)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'configdesc.quartz.job.create.enable.yn' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Domyślny okres przechowywania danych Quartz Job przed czyszczeniem', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'configdesc.quartz.job.datapurge.retention' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Ścieżka pakietu Quartz Job', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'configdesc.quartz.job.package' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Okres automatycznego usuwania nieaktywnych kont (w dniach)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'configdesc.unuser.delete.period' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Okres automatycznej blokady nieaktywnych kont (w dniach)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'configdesc.unuser.lock.period' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Data utworzenia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.104.registrdate' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'ID zbioru danych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.152.lbldatasetid' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nazwa zbioru danych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.153.lbldatasetnm' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Sprawdź okres projektu.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.189.msgprojectperiod' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Powiadomienie o usunięciu projektu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.296.notiprjdel' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Powiadomienie e-mail o zbliżającym się końcu okresu użytkowania środowiska deweloperskiego', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.323.msganlyenvexpiremailtitle' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Trwa zatrzymywanie środowiska deweloperskiego.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.335.msganlyenvstop' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Zużycie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.376.lblusageqty' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'ID historii zatwierdzenia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.395.lblaprvhistid' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Typ zmiany zatwierdzenia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.399.lblaprvhisttype' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Status artefaktu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.494.lblInferModelStatus' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Obraz artefaktu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.510.lblInferModelImgPath' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Opis projektu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.6.lblprojectcont' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nazwa projektu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.612.Aanalysistasknm' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nazwa usługi', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.772.lblinfersvcnm' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nazwa modelu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.802.lblmodelnm' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'ID obrazu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.94.imgid' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nazwa obrazu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.95.imgnm' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Obraz został zapisany.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.973.imgsavesuccess' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Obraz niestandardowy został zapisany.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.986.successfullySavedCustomImg' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nie udało się zapisać obrazu niestandardowego.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.987.failedToSavedCustomImg' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nie udało się usunąć zapisanego obrazu.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.995.imgdeletefail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = '{0} jest nieprawidłowy.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'err.13.isInvalid' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wystąpił wyjątek podczas przesyłania plików danych.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'err.24.uplDataFile' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Istnieją zduplikowane informacje.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'err.3.duplicateInfo' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nie udało się zaktualizować GPU ConfigMap.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'err.32.failUpdateGpuConfigmap' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = '{0} jest wymagany.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'err.7.isRequired' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Kod elementu dostępu jest wymagany.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'err.personalagent.accessinfo.itemRequired' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'UUID żądania klienta jest wymagany.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'err.personalagent.clientReqUuid.required' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'W stanie ACTIVE mapowanie usługi nie może być puste.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'err.personalagent.connection.mappingRequiredWhenActive' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Zduplikowane żądanie zostało już przetworzone.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'err.personalagent.duplicate.conflict' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nazwa (tytuł) jest wymagana.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'err.personalagent.name.required' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = '{0} jest nieprawidłowy.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'errors.invalid' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = '{0} jest wymagany.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'errors.required' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Zbieranie dokumentów tymczasowo wstrzymane', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'genkl.notifyDocStoreStatus.mail.title' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nie znaleziono informacji o Parser {0}.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'genkl.sportal.err.PARSER_DETAIL_NOT_FOUND' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nazwa agenta', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'gentext.aiservice.service.name' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Typ agenta', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'gentext.aiservice.service.type' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nazwa potwierdzonego modelu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'gentext.llmops.train.confirmModelName' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Data trenowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'gentext.llmops.train.date' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nazwa trenowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'gentext.llmops.train.name' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Status trenowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'gentext.llmops.train.status' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Dane treningowe', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'gentext.llmops.train.trainingData' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Łączna liczba wywołań', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'gentext.metering.label.callcountsum' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Tokeny wejściowe', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'gentext.metering.label.inputtoken' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Łącznie tokenów wejściowych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'gentext.metering.label.inputtokensum' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Typ modelu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'gentext.metering.label.modeltype' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nazwa modułu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'gentext.metering.label.modulename' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Tokeny wyjściowe', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'gentext.metering.label.outputtoken' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Łącznie tokenów wyjściowych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'gentext.metering.label.outputtokensum' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Łącznie tokenów', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'gentext.metering.label.tokensum' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nie można usunąć wbudowanego profilu.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'gpu.profile.message.cannotDeleteBuiltInProfile' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nie można zaktualizować wbudowanego profilu.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'gpu.profile.message.cannotUpdateBuiltInProfile' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nieprawidłowy typ profilu.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'gpuvirtual.err.invalidProfileType' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nieprawidłowy typ widoku.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'gpuvirtual.err.invalidViewType' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Usuwanie IMPEX zakończone', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'impex.hist.deleteDone' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Zażądano usunięcia IMPEX', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'impex.hist.deleteReq' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Pobieranie zakończone', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'impex.hist.downloadDone' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Utworzono EXPORT', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'impex.hist.exportCreate' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Zaktualizowano EXPORT', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'impex.hist.exportUpdate' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Import został zakończony pomyślnie.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'impex.hist.import.completed' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Żądanie zakończenia nie powiodło się.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'impex.hist.import.err.artifactComplete' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nie udało się zweryfikować informacji meta.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'impex.hist.import.err.metaParsing' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = '[{0}] {1} - Wystąpił błąd podczas importu.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'impex.hist.import.err.modelSave' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Żądanie konwersji nie powiodło się.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'impex.hist.import.warn.inferModelConvert' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Utworzono IMPORT', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'impex.hist.importCreate' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Zażądano ponownego wykonania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'impex.hist.restartReq' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wycofanie artefaktu zakończone: wersja {0}', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'inference.deployhist.modelRollbackCompleteVersion' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Rozpoczęto wycofanie artefaktu: wersja {0}', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'inference.deployhist.modelRollbackStartVersion' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wersja modelu: {0} błąd anulowania aktualizacji - czyszczenie endpointu nie powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'inference.deployhist.modelUpgradeCancelEndpointCleanupFail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Anulowanie aktualizacji artefaktu nie powiodło się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'inference.deployhist.modelUpgradeCancelFailed' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Aktualizacja artefaktu anulowana', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'inference.deployhist.modelUpgradeCancelled' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Aktualizacja artefaktu zakończona: wersja {0} / {1} / {2}', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'inference.deployhist.modelUpgradeCompleteDetailed' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Aktualizacja artefaktu zakończona: wersja {0}', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'inference.deployhist.modelUpgradeCompleteVersion' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wersja modelu: {0} aktualizacja nie powiodła się.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'inference.deployhist.modelUpgradeFailVersion' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wdrożenie produkcyjne aktualizacji artefaktu zakończone.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'inference.deployhist.modelUpgradeProdDeployComplete' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Rozpoczęto aktualizację artefaktu: wersja {0} / {1} / {2}', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'inference.deployhist.modelUpgradeStartDetailed' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Utworzono nową usługę', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'inference.deployhist.serviceCreated' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Aktualizacja nie powiodła się: zmiana endpointu nie powiodła się', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'inference.deployhist.upgradeEndpointChangeFailed' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nieprawidłowy selektor węzła środowiska wnioskowania.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'inference.environment.nodeselector.invalid' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nie można wykonać kopiowania artefaktu.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'inference.message.modelCopyUnavailable' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Kopiowanie artefaktu (async) zostało zakończone.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'inference.runhist.artifactCopyAsyncComplete' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Kopiowanie artefaktu zostało zakończone.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'inference.runhist.artifactCopyComplete' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nie udało się usunąć Security Group Rule.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'inference.runhist.deleteSecurityGroupRuleFailSimple' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Żądanie utworzenia usługi z HUB API.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'inference.runhist.serviceCreateRequestHubApi' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Żądanie wymuszonego zatrzymania usługi z HUB API.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'inference.runhist.serviceForceStopRequestHubApi' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Żądanie przywrócenia usługi z HUB API.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'inference.runhist.serviceResetRequestHubApi' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Żądanie uruchomienia usługi z HUB API.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'inference.runhist.serviceStartRequestHubApi' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Żądanie zatrzymania usługi z HUB API.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'inference.runhist.serviceStopRequestHubApi' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wystąpił wyjątek podczas zadania wsadowego czyszczenia harmonogramów wnioskowania :: {0}', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'inference.schedulinghist.batchCleanupException' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wystąpił wyjątek podczas zadania wsadowego tworzenia harmonogramów wnioskowania :: {0}', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'inference.schedulinghist.batchCreateException' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wystąpił wyjątek podczas zadania wsadowego monitorowania statusu k8s harmonogramów wnioskowania :: {0}', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'inference.schedulinghist.batchMonitorException' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Zbiór danych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'llm.file.dataset' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wdrożenie Flow nie powiodło się.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'llm.flow.async.deploy.failed' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Base Model nie istnieje', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'llm.model.copyunavailable' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Istnieje wdrożony artefakt.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'llm.model.existsinfermodeldeploy' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nie można scalić modeli zaimportowanych przez import modelu.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'llm.model.merge.importedmodel' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Hash zbioru danych już istnieje.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'llm.ops.dataset.hash.already.exists' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Żądanie oceny nie powiodło się.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'llm.ops.eval.request.fail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nie udało się usunąć katalogu artefaktu.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'llm.ops.infer.delete.fail.directory' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nie udało się usunąć woluminu artefaktu.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'llm.ops.infer.delete.fail.volume' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Bezpośrednia konfiguracja opcji Gunicorn', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'llm.ops.infer.LLMINFPARAM_01_99' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Czy włączyć zbieranie Prometheus /metrics (domyślnie: true)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'llm.ops.infer.LLMINFPARAM_02_6' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Dostosowanie konfiguracji modelu Hugging Face', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'llm.ops.infer.LLMINFPARAM_04_12' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Współczynnik wykorzystania pamięci GPU', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'llm.ops.infer.LLMINFPARAM_04_2' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Bezpośrednia konfiguracja opcji uruchomieniowych vLLM', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'llm.ops.infer.LLMINFPARAM_04_99' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Bezpośrednia konfiguracja opcji uruchomieniowych TEI', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'llm.ops.infer.LLMINFPARAM_07_99' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Czy używać ElasticSearch (przy true ID, PW i HOSTS ustawiane są przez zmienne środowiskowe)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'llm.ops.infer.LLMINFPARAM_08_2' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Maksymalny rozmiar przesyłanego pliku (MB)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'llm.ops.infer.LLMINFPARAM_09_1' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Limit czasu żądania vLLM (sekundy)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'llm.ops.infer.LLMINFPARAM_09_5' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Poziom logowania aplikacji Parser (domyślnie: info)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'llm.ops.infer.LLMINFPARAM_09_6' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Model Extraction - włączenie wejścia wideo (domyślnie: false)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'llm.ops.infer.LLMINFPARAM_10_6' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Model Extraction - dodatkowe opcje uruchomieniowe', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'llm.ops.infer.LLMINFPARAM_10_7' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Model Layout - dodatkowe opcje uruchomieniowe', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'llm.ops.infer.LLMINFPARAM_11_6' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Bezpośrednia konfiguracja opcji uruchomieniowych Furiosa-LLM', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'llm.ops.infer.LLMINFPARAM_12_99' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Minimalna poprawa metryki wydajności modelu uwzględniana przez early stopping', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'llm.ops.train.LLMHYPPARAM_02_12' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Metryka oceny', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'llm.ops.train.LLMHYPPARAM_03_4' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Klasyfikacja danych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'mdm.119.dataSetClsf' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nazwa Job Pipeline', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'mdm.126.jobPipelineNm' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nazwa zbioru danych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'mdm.2.dataSetNm' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nazwa modelu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'mdm.34.modelNm' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Typ analizy', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'mdm.37.analysisTp' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Publiczny', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'mdm.372.lblPublic' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Prywatny', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'mdm.373.lblPrivate' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Środowisko deweloperskie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'mdm.38.analysisEnv' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Publiczny (Y/N)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'mdm.415.modelPublicYn' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Szczegóły typu analizy', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'mdm.53.analysisTpDtl' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Przesyłanie pliku nie powiodło się!', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'mdm.56.msgFailFileUp' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Kod weryfikacyjny resetowania hasła', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'msg.1002.passresetc' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Hasło logowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'msg.1003.loginpassd' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Kod ogólny już istnieje. Sprawdź.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'msg.1033.commalexit' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Istnieją zduplikowane informacje.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'msg.1050.duplicainfoex' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Sprawdź wolumin użytkownika. Nie można montować katalogów systemowych.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'msg.1092.userVolumeValidation' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'modelId jest wymagany', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'msg.1135.msgNullModelId' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'modelVer jest wymagany', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'msg.1136.msgNullModelVer' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'ProjectId jest wymagany', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'msg.1137.msgNullProjectId' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'ClusterId jest wymagany', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'msg.1138.msgNullClusterId' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'ModelNm jest wymagany', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'msg.1140.msgNullModelNm' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'source jest wymagany', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'msg.1142.msgNullArrSrcFileNm' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'publicYn jest wymagany', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'msg.1143.msgNullPublicYn' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nieprawidłowy kod typu analizy!', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'msg.1145.msgInvalidAnalysisType' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nie udało się przetworzyć JSON', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'msg.1166.jsonParseError' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Zapis nie powiódł się.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'msg.659.failsav' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Usunięty Job', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'spm.65.DeletedJob' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Typ trenowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'train.label.reqtype' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Usuwanie użytkowników nieaktywnych długoterminowo : cel {0} / Keycloak powodzenie {1} / Keycloak niepowodzenie {2} / Portal powodzenie {3} / Portal niepowodzenie {4}', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'user.batch.log.delete.unused' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Blokada kont użytkowników nieaktywnych długoterminowo powiodła się: zablokowano {0} kont', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'user.batch.log.lock.unused.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'E-mail wysłany pomyślnie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'user.batch.log.send.mail.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Synchronizacja informacji o użytkownikach Keycloak - nowi {0} / nowi nieudani {1} / zaktualizowani {2} / aktualizacje nieudane {3} / usunięci {4} / usunięcia nieudane {5}', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'user.batch.log.sync.keycloak' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Przetwarzanie powiadomień o wygaśnięciu środowisk deweloperskich', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'user.batch.send.mail.env' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Zadanie wsadowe e-mail dla użytkowników nieaktywnych długoterminowo ({0} dni / {1} dni / {2} dni)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'user.batch.send.mail.unused' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Zadanie wsadowe e-mail z informacją o wykorzystaniu danych osobowych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'user.batch.send.privacymail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Zatrzymanie środowisk deweloperskich', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'user.batch.stop.env' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Synchronizacja informacji o użytkownikach Keycloak', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'user.batch.sync.keycloak' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Typ etykiety', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'vision.16.labeltype' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Informacje o współrzędnych Box etykietowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'vision.label.labelBoxCoordInfo' AND LANG = 'pl';
```
