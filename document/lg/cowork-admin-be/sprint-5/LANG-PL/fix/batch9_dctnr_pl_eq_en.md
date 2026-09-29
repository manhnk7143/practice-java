# Lô 9 — `tbl_dctnr_mgmt` — các dòng `pl` = `en` nguyên văn (192 dòng → 176 UPDATE, 16 giữ nguyên)

> **Trạng thái (16/09):** ✅ đã chạy 15/09 — 175/176 khớp DB; `dlp.166.lblquotamemory` đã bị lô 11 ghi đè đúng chủ ý (`Mem`) (đối chiếu DB 16/09 bằng hash từng dòng). 8 dòng `ko` = `en` sẽ được lô 10 trả về `en`.

> Nguồn: query DB 15/09 — `LANG='pl'` có `LABLE_NM` trùng hệt bản `en` (192 dòng). Bản dịch lấy từ lô 5/6 (đã review); **các key này đã được gỡ khỏi lô 5/6** để không chạy trùng.
> Chạy độc lập được. Sau khi chạy bấm **Apply** ở màn Dictionary (reload cache `DapDatabaseMessageSource`; restart chỉ cần khi nhiều pod).

```sql
-- kiểm tra trước/sau (kỳ vọng 192 → 16)
SELECT CAST(COUNT(*) AS CHAR) AS n FROM tbl_dctnr_mgmt p JOIN tbl_dctnr_mgmt e ON e.DCTNR_CODE = p.DCTNR_CODE AND e.LANG = 'en'
WHERE p.LANG = 'pl' AND TRIM(p.LABLE_NM) = TRIM(e.LABLE_NM) AND TRIM(e.LABLE_NM) <> '';
```

## Bảng đối chiếu (176 dòng sửa)

| DCTNR_CODE | ko | en = pl hiện tại | **pl mới** |
|---|---|---|---|
| `alert.message.servicegateway.prodready.success` | Inference Model [{0} v{1}] atftDeployPhase updated to: {2} | Inference Model [{0} v{1}] atftDeployPhase updated to: {2} | **Model wnioskowania [{0} v{1}] – atftDeployPhase zmieniono na: {2}** |
| `alert.message.serving.prodready.success` | Inference Model [{0} v{1}] atftDeployPhase updated to: {2} | Inference Model [{0} v{1}] atftDeployPhase updated to: {2} | **Model wnioskowania [{0} v{1}] – atftDeployPhase zmieniono na: {2}** |
| `alert.message.stageserving.prodready.success` | Inference Model [{0} v{1}] atftDeployPhase updated to: {2} | Inference Model [{0} v{1}] atftDeployPhase updated to: {2} | **Model wnioskowania [{0} v{1}] – atftDeployPhase zmieniono na: {2}** |
| `alert.message.testserving.prodready.success` | Inference Model [{0} v{1}] atftDeployPhase updated to: {2} | Inference Model [{0} v{1}] atftDeployPhase updated to: {2} | **Model wnioskowania [{0} v{1}] – atftDeployPhase zmieniono na: {2}** |
| `alert.message.training.main.confirm.completed` | 대표모델을 자동으로 확정하였습니다. | The main model was confirmed automatically. | **Model główny został automatycznie potwierdzony.** |
| `alert.message.training.model.auto.upgrade.completed` | 모델이 자동으로 업그레이드되었습니다. ({0}) | The model was upgraded automatically. ({0}) | **Model został automatycznie uaktualniony. ({0})** |
| `analysis.footer.homepage` | LG CNS 홈페이지 | LG CNS Homepage | **Strona główna LG CNS** |
| `analysis.quick.login` | 로그인이 필요합니다 | Login Is Required. | **Wymagane logowanie.** |
| `analysis.start.portmapped` | 분석이미지 기본 포트 설정됨 | mapped default https ports | **Ustawiono domyślne porty obrazu analitycznego** |
| `awx.admin.platform` | 플랫폼 | Platform | **Platforma** |
| `awx.foundation.file.copy.in.progress` | 복사 중입니다. | Copying is in progress. | **Trwa kopiowanie.** |
| `awx.foundation.imgsave.err.timeout` | 처리 시간이 초과되었습니다. | The operation timed out. | **Przekroczono limit czasu operacji.** |
| `awx.hub.agentgateway.error.external.alreadyDeregistered` | 이미 등록해제상태입니다. | It is already deregistered. | **Brama jest już wyrejestrowana.** |
| `awx.hub.agentgateway.error.vmcp.duplicated` | 기존에 등록된 vMCP가 존재합니다. | There is an existing vMCP. | **Istnieje już zarejestrowany vMCP.** |
| `awx.hub.artifact.deploy.error.auth` | 권한이 부족합니다. | Insufficient permissions. | **Niewystarczające uprawnienia.** |
| `awx.hub.endpoint.error.018` | {0} 클러스터에 STUDIO_ADMIN_URL 속성을 찾을 수 없습니다. | The STUDIO_ADMIN_URL property could not be found in cluster {0}. | **Nie znaleziono właściwości STUDIO_ADMIN_URL w klastrze {0}.** |
| `awx.hub.endpoint.error.023` | 아직 인증적용된 vMCP 는 지원되지 않습니다. | Authenticated vMCPs are not supported yet. | **vMCP z zastosowanym uwierzytelnianiem nie są jeszcze obsługiwane.** |
| `awx.hub.gallery.excel.common.cluster` | 클러스터 | Cluster | **Klaster** |
| `awx.hub.gallery.excel.common.platform` | 플랫폼 | Platform | **Platforma** |
| `awx.hub.gallery.excel.common.register` | 등록자 | Registrant | **Rejestrujący** |
| `awx.hub.gallery.mcp.err.004` | {0} 형식이 올바르지 않습니다. | {0} format is incorrect. | **Format {0} jest nieprawidłowy.** |
| `awx.hub.observability.collector.err.config` | Collector URI가 설정되지 않았습니다. DB의 INFER_COLLECTOR_URL_FROM_PORTAL 클러스터 속성을 확인하세요. | The Collector URI is not configured. Check the INFER_COLLECTOR_URL_FROM_PORTAL cluster property in the DB. | **Nie skonfigurowano URI kolektora. Sprawdź właściwość klastra INFER_COLLECTOR_URL_FROM_PORTAL w bazie danych.** |
| `awx.hub.observability.externalai.access.err.notFound` | 화이트리스트 항목을 찾을 수 없습니다. | The whitelist entry was not found. | **Nie znaleziono wpisu na białej liście.** |
| `awx.hub.observability.externalai.provider.err.notFound` | 공급사를 찾을 수 없습니다. | The provider was not found. | **Nie znaleziono dostawcy.** |
| `awx.hub.observability.externalai.raw.col.cost` | 비용 | Cost | **Koszt** |
| `awx.hub.observability.externalai.raw.col.costUnit` | 비용단위 | Cost Unit | **Jednostka kosztu** |
| `awx.hub.observability.externalai.raw.col.empNo` | 사번 | Emp. No | **Nr pracownika** |
| `awx.hub.observability.externalai.raw.col.model` | 모델 | Model | **Model** |
| `awx.hub.observability.externalai.raw.col.orgNm` | 조직명 | Organization | **Organizacja** |
| `awx.hub.observability.externalai.raw.col.provider` | 공급사 | Provider | **Dostawca** |
| `awx.hub.observability.externalai.raw.col.tokenCache` | cache토큰 | Cache Tokens | **Tokeny cache** |
| `awx.hub.observability.externalai.raw.col.usageCategory` | 사용목적 | Capability | **Cel użycia** |
| `awx.hub.observability.externalai.raw.col.userEmail` | 이메일 | Email | **E-mail** |
| `awx.hub.observability.externalai.usage.err.invalidDimension` | 지원하지 않는 집계 축(dimension)입니다. | Unsupported aggregation dimension. | **Nieobsługiwany wymiar agregacji.** |
| `awx.hub.observability.metering.excel.header.agentId` | Agent ID | Agent ID | **ID agenta** |
| `awx.hub.observability.metering.excel.header.flowId` | Flow ID | Flow ID | **ID przepływu** |
| `awx.hub.observability.metering.excel.header.internalTokenRatio` | 내부 토큰 비율 | Internal Token Ratio | **Udział tokenów wewnętrznych** |
| `awx.hub.observability.metering.excel.header.modelId` | 모델 ID | Model ID | **ID modelu** |
| `awx.hub.observability.metering.excel.header.module` | 모듈 | Module | **Moduł** |
| `awx.hub.observability.metering.excel.header.providerId` | 제공자 ID | Provider ID | **ID dostawcy** |
| `awx.hub.observability.metering.excel.header.providerName` | 제공자명 | Provider | **Dostawca** |
| `awx.hub.observability.metering.excel.summary.callSourceInternal` | 내부 | Internal | **Wewnętrzne** |
| `awx.hub.observability.metering.excel.summary.clusterFilter` | 클러스터 | Cluster | **Klaster** |
| `awx.hub.observability.metering.excel.summary.criteriaFilter` | 통계 기준 | Criteria | **Kryteria** |
| `awx.hub.observability.metering.excel.summary.generatedAt` | 다운로드 생성 시각 | Generated At | **Wygenerowano** |
| `awx.hub.observability.metering.excel.summary.modelIdFilter` | 모델 | Model | **Model** |
| `awx.hub.observability.metering.excel.summary.module` | 모듈 | Module | **Moduł** |
| `awx.hub.observability.metering.excel.summary.period` | 조회 기간 | Period | **Okres** |
| `awx.hub.observability.metering.excel.summary.providerFilter` | 제공자 | Provider | **Dostawca** |
| `awx.hub.observability.metric.insight.approach` | {0}({1})이 임계값({2})에 근접하고 있습니다. | {0} ({1}) is approaching the threshold ({2}). | **{0} ({1}) zbliża się do progu ({2}).** |
| `awx.hub.observability.metric.insight.exceed` | {0}({1})이 임계값({2})을 초과했습니다. | {0} ({1}) exceeded the threshold ({2}). | **{0} ({1}) przekroczył próg ({2}).** |
| `awx.hub.observability.metric.insight.token.surge` | {0}이 {1}부터 baseline 대비 급증했습니다. | {0} surged against the baseline since {1}. | **{0} gwałtownie wzrósł względem wartości bazowej od {1}.** |
| `awx.hub.observability.metric.label.rpm` | 분당 요청 건수 | Requests per minute | **Żądania na minutę** |
| `awx.hub.observability.performance.err.graphInterrupted` | 그래프 조회 중 인터럽트가 발생했습니다. | Graph retrieval was interrupted. | **Pobieranie wykresu zostało przerwane.** |
| `awx.hub.observability.trace.err.attributeKeyTooLong` | attributeKey는 200자를 초과할 수 없습니다. | attributeKey cannot exceed 200 characters. | **attributeKey nie może przekraczać 200 znaków.** |
| `awx.hub.observability.trace.err.busy` | 조회 요청이 많아 잠시 후 다시 시도해주세요. | Too many concurrent trace queries. Please try again shortly. | **Zbyt wiele równoczesnych zapytań trace. Spróbuj ponownie za chwilę.** |
| `awx.hub.observability.trace.err.dashboardNotFound` | Grafana에서 Dashboard를 찾을 수 없습니다. | The dashboard could not be found in Grafana. | **Nie znaleziono dashboardu w Grafana.** |
| `awx.kl.chunker.process.modifyTest` | 프로그램 수정-검증/테스트 | Program Modify - Verification/Test | **Modyfikacja programu – weryfikacja/test** |
| `awx.kl.parser.process.modifyTest` | 프로그램 수정-검증/테스트 | Program Modify - Verification/Test | **Modyfikacja programu – weryfikacja/test** |
| `awx.kl.project.hist.stepStart` | {0}를 시작합니다. | Starting {0}. | **Rozpoczynanie {0}.** |
| `awx.obs.span.item.notfound` | Span Item을 찾을 수 없습니다. spanItemId={0} | Span Item was not found. spanItemId={0} | **Nie znaleziono elementu Span. spanItemId={0}** |
| `big.121.execstatus` | 실행상태 | Status | **Status wykonania** |
| `big.327.hour` | 시 | Hour | **Godzina** |
| `com.106.createuser` | 최초변경자  | First Modifier | **Pierwszy modyfikujący** |
| `com.12.num` | No | No | **Nr** |
| `com.13.affiliation` | 소속 | Affiliation | **Przynależność** |
| `com.14.department` | 부서 | Department | **Dział** |
| `com.197.title` | 제목 | Title | **Tytuł** |
| `com.198.writer` | 작성자 | Writer | **Autor** |
| `com.34.yes` | 예 | Yes | **Tak** |
| `com.35.no` | 아니오 | No | **Nie** |
| `com.38.Coname` | 회사명 | Company | **Firma** |
| `com.387.min` | 분 | Minute | **Minuta** |
| `com.483.lang` | 언어 | Language | **Język** |
| `com.5.company` | 소속회사 | Company | **Firma** |
| `com.6.email` | 이메일 | Email | **E-mail** |
| `com.670.learn` | 학습 | Train | **Trenowanie** |
| `com.79.order` | 순서 | Order | **Kolejność** |
| `com.827.cost` | 비용 | Cost | **Koszt** |
| `com.845.alreadystop` | 이미 정지 중입니다. | It is already stopping | **Trwa już zatrzymywanie** |
| `common.label.cancel` | 취소 | CANCEL | **ANULUJ** |
| `common.label.confirm` | 확인 | CONFIRM | **POTWIERDŹ** |
| `common.label.create` | 추가 | CREATE | **DODAJ** |
| `common.label.defaultOption` | -- 선택하세요 -- | -- SELECT -- | **-- WYBIERZ --** |
| `common.label.delete` | 삭제 | DELETE | **USUŃ** |
| `common.label.list` | 목록 | LIST | **LISTA** |
| `common.label.no` | 번호 | No. | **Nr** |
| `common.label.pages` | 페이지 | Pages | **Strony** |
| `common.label.rows` | 건 | rows | **wierszy** |
| `common.label.rowsPerPage` | 개씩 | rows per page | **wierszy na stronę** |
| `common.label.save` | 저장 | SAVE | **ZAPISZ** |
| `common.label.update` | 수정 | UPDATE | **AKTUALIZUJ** |
| `configdesc.auth.mfa.required.yn` | MFA 필수 적용 여부 | MFA Required | **Wymagane MFA** |
| `configdesc.keycloak.syncUser.default.locale` | Keycloak 사용자 언어 기본 설정 | Default language for Keycloak users | **Domyślny język dla użytkowników Keycloak** |
| `configdesc.loginpage.custom.url` | 기본 제공 로그인 페이지를 사용하지 않을 경우 별도 로그인 페이지 URL 작성 | If using the custom login page, provide a separate login page URL | **Jeśli domyślna strona logowania nie jest używana, podaj adres URL osobnej strony logowania** |
| `configdesc.quartz.job.timeout` | Quartz Job timeout | Quartz Job timeout | **Limit czasu Quartz Job** |
| `dlp.103.registrant` | 등록자 | Creator | **Twórca** |
| `dlp.135.lblcreationuser` | 생성자 | Creator | **Twórca** |
| `dlp.166.lblquotamemory` | Mem | Mem | **Pamięć** |
| `dlp.18.anlyenvid` | 프레임워크 ID | Framework ID | **ID frameworka** |
| `dlp.19.anlyenvnm` | 프레임워크 명 | Framework Nme | **Nazwa frameworka** |
| `dlp.209.lblendyn` | 종료여부 | End YN | **Zakończono** |
| `dlp.31.pupsimg` | 용도 | Purpose | **Przeznaczenie** |
| `dlp.414.lblApprover` | 승인자 | Approver | **Zatwierdzający** |
| `dlp.414.msginstrequestsuccess` | 인스턴스 삭제 요청 성공하였습니다. 삭제 완료까지 시간이 다소 지연됩니다. | Success to request for delete the instance. <br>It will take for a while to complete. | **Żądanie usunięcia instancji powiodło się. <br>Zakończenie może chwilę potrwać.** |
| `dlp.417.lblAprvPhase` | 결재 단계 | Phase | **Etap zatwierdzania** |
| `dlp.8.lblfnmod` | 최종수정자 | Last Modifier | **Ostatnio modyfikował** |
| `dlp.949.aprvreqtypefinish` | 완료 | approved | **zatwierdzono** |
| `dlp.979.scheduleMailTypeFinish` | 완료 | finished | **zakończono** |
| `dlp.notifymgmt.msgSmsEnvNotify` | [envInfo]이/가 생성 statusCode 상태입니다. | [envInfo] is in a creation statusCode state. | **[envInfo] jest w stanie tworzenia statusCode.** |
| `dlp.notifymgmt.msgSmsInstInconNotify` | [envInfo]이/가 인스턴스 불일치(typesNm) 상태입니다. | [envInfo] is in instance inconsistency(typesNm) state. | **[envInfo] jest w stanie niezgodności instancji (typesNm).** |
| `err.14.status` | 현재 상태가 {0}에 해당하지 않습니다. | Status is not {0}. | **Bieżący status nie odpowiada {0}.** |
| `err.15.alreadyStop` | 이미 정지 중입니다. | It is already stopping. | **Trwa już zatrzymywanie.** |
| `err.16.isDuplicated` | {0}는 중복되었습니다. | {0} is duplicated. | **{0} jest zduplikowany.** |
| `err.26.tooManyIter` | 반복 횟수가 너무 많습니다. 최대 3회까지만 선택해 주세요. | Too many iterations - Please choose at most 3 iterations. | **Zbyt wiele iteracji – wybierz maksymalnie 3.** |
| `err.6.notAuthorized` | 권한이 없습니다. | Not authorized. | **Brak uprawnień.** |
| `err.personalagent.notFound` | 요청한 Personal Agent를 찾을 수 없습니다. | Personal Agent not found. | **Nie znaleziono żądanego Personal Agent.** |
| `err.personalagent.transition.conflict` | 현재 상태에서 허용되지 않는 상태 전이입니다. | Status transition not allowed in the current state. | **Zmiana stanu niedozwolona w bieżącym stanie.** |
| `errors.url` | {0}은(는) URL 형식이 아닙니다. | {0}is an invalid URL. | **{0} nie jest prawidłowym adresem URL.** |
| `gateway.route.validation.duplicateHost` | 동일 클러스터에 이미 같은 Host를 사용하는 Route가 있습니다. | A route using the same host already exists in the cluster. | **W tym klastrze istnieje już Route używający tego samego hosta.** |
| `genkl.sportal.err.USER_META_TYPE_ERROR` | 사용자 정의 메타의 값이 올바르지 않습니다.<br/>{0} 타입 | Invalid value for user meta.<br/>{0} type | **Nieprawidłowa wartość metadanych użytkownika.<br/>typ {0}** |
| `gentext.aiservice.service.id` | Agent ID | Agent ID | **ID agenta** |
| `gentext.llmops.notyetConfirmftdmdl` | Fine-tuned 모델 확정이 진행중입니다. | Model confirmation is in progress. | **Trwa potwierdzanie modelu dostrojonego.** |
| `gentext.llmops.train.tuningMethod` | Tuning 방법 | Tuning Method | **Metoda dostrajania** |
| `gentext.llmops.train.tuningTech` | 학습 기법 | Tuning Techniques | **Techniki trenowania** |
| `gentext.metering.label.key` | 키 | Key | **Klucz** |
| `gentext.metering.label.provider` | 제공사 | Provider | **Dostawca** |
| `gpuvirtual.err.profileNotFound` | GPU 프로파일을 찾을 수 없습니다. | GPU profile not found. | **Nie znaleziono profilu GPU.** |
| `impex.hist.import.running` | Import를 시작합니다. | Import is starting. | **Rozpoczynanie importu.** |
| `inference.runhist.modelRollbackRequest` | 모델 롤백을 요청합니다. | Requesting the model rollback. | **Żądanie wycofania modelu.** |
| `inference.runhist.modelUpgradeCancelRequest` | 모델 업그레이드 취소를 요청합니다. | Requesting the model upgrade cancellation. | **Żądanie anulowania aktualizacji modelu.** |
| `inferproxy.message.noProxy` | Proxy 정보가 존재하지 않습니다. | Proxy does not exist. | **Proxy nie istnieje.** |
| `llm.flow.create.notExistsFlow` | Flow json이 없습니다. | Flow json is empty | **Brak Flow json** |
| `llm.flow.not.exist` | Flow가 존재하지 않습니다. | Flow does not exist. | **Flow nie istnieje.** |
| `llm.mcpsettings.error.detail.notools` | 조회된 MCP Tool이 없습니다. | No MCP tools were found. | **Nie znaleziono żadnych MCP Tool.** |
| `llm.model.existsRetrain` | 해당 모델을 base model로 재학습(adapter)한 이력이 존재합니다. | This model has been used as a base for re-training(adapter). | **Istnieje historia ponownego trenowania (adapter) z tym modelem jako modelem bazowym.** |
| `llm.model.existsRetrainModel` | 해당 모델을 base model로 재학습(adapter)한 모델이 존재합니다. | There is a adapter model that has been re-trained using this model as the base model. | **Istnieje model adaptera ponownie wytrenowany z tym modelem jako modelem bazowym.** |
| `llm.model.existstrainmodel` | 해당 모델을 base model로 학습(adapter)한 모델이 존재합니다. | There is a adapter model that has been trained using this model as the base model. | **Istnieje model adaptera wytrenowany z tym modelem jako modelem bazowym.** |
| `llm.model.merge.alreadymerged` | 해당 어댑터 모델은 이미 머지 완료되었습니다. | This adapter model is already merged | **Ten model adaptera został już scalony.** |
| `llm.model.notvalidmodel` | 유효한 모델이 존재하지 않습니다. | No valid model exists. | **Brak prawidłowego modelu.** |
| `llm.ops.infer.LLMINFPARAM_01_6` | Gunicorn 로그 레벨 지정 (디폴트: critical) | Gunicorn log level (default: critical) | **Poziom logowania Gunicorn (domyślnie: critical)** |
| `llm.ops.infer.LLMINFPARAM_04_9` | 가중치 양자화 시 사용되는 방법 설정 | Set the method used for weight quantization | **Metoda używana do kwantyzacji wag** |
| `llm.ops.infer.LLMINFPARAM_08_3` | ElasticSearch ID 설정 | Set the ElasticSearch ID | **ID ElasticSearch** |
| `llm.ops.infer.LLMINFPARAM_10_1` | Extraction 모델 - Gpu Utilization | Extraction model - GPU utilization | **Model Extraction - wykorzystanie GPU** |
| `llm.ops.infer.LLMINFPARAM_10_5` | Extraction 모델 - 가중치 양자화 시 사용되는 방법 설정 | Extraction model - method used for weight quantization | **Model Extraction - metoda używana do kwantyzacji wag** |
| `llm.ops.infer.LLMINFPARAM_11_1` | Layout 모델 - Gpu Utilization | Layout model - GPU utilization | **Model Layout - wykorzystanie GPU** |
| `llm.ops.infer.LLMINFPARAM_11_5` | Layout 모델 - 가중치 양자화 시 사용되는 방법 설정 | Layout model - method used for weight quantization | **Model Layout - metoda używana do kwantyzacji wag** |
| `llm.ops.train.LLMHYPPARAM_01_6` | LoRA 네트워크의 모듈 rank | Module rank of the LoRA network | **Rank modułu sieci LoRA** |
| `llm.ops.train.LLMHYPPARAM_01_8` | LoRA 네트워크의 과적합 방지를 위한 뉴런 제거 비율 | Neuron dropout rate for preventing overfitting in the LoRA network | **Współczynnik dropout neuronów zapobiegający przeuczeniu sieci LoRA** |
| `llm.ops.train.LLMHYPPARAM_02_16` | 분산 학습 과정에서 optimizer state, gradient, parameter는 복제되어 메모리 사용률이 높음. Zero stage 2와 3는 각각 위 세 가지 중 일부 혹은 전체의 파티셔닝을 지원하여 메모리 사용량을 줄여줌.<br>- Zero Stage2 : Optimizer state partitioning, Gradient partitioning  적용<br>- Zero Stage3 : Optimizer state partitioning, Gradient partitioning, Parameter partitioning  적용 | In the distributed training process, optimizer state, gradient, and parameters are duplicated, resulting in high memory usage. Zero stage 2 and 3 each support partitioning of some or all of the above three to reduce memory usage.<br>- Zero Stage2: Optimizer state partitioning, Gradient partitioning applied<br>- Zero Stage3: Apply Optimizer state partitioning, Gradient partitioning, Parameter partitioning | **W trenowaniu rozproszonym stan optymalizatora, gradienty i parametry są replikowane, co powoduje wysokie zużycie pamięci. Zero stage 2 i 3 obsługują partycjonowanie części lub wszystkich z tych trzech elementów, zmniejszając zużycie pamięci.<br>- Zero Stage2: partycjonowanie stanu optymalizatora i gradientów<br>- Zero Stage3: partycjonowanie stanu optymalizatora, gradientów i parametrów** |
| `llm.ops.train.LLMHYPPARAM_02_20` | 저장되는 체크포인트의 총 개수 | The total amount of checkpoints | **Łączna liczba zapisywanych checkpointów** |
| `llm.ops.train.LLMHYPPARAM_02_6` | learning rate 변경 전략 | Strategies for changing learning rate | **Strategia zmiany learning rate** |
| `llm.ops.train.LLMHYPPARAM_03_2` | 학습에 사용할 Loss | Loss for train | **Loss używany do trenowania** |
| `llm.ops.train.LLMHYPPARAM_04_09` | 선호 답변에 대한 negative log likelihood loss의 강도를 조절하는 가중치 | Weight for negative log likelihood loss on preferred responses | **Waga negative log likelihood loss dla odpowiedzi preferowanych** |
| `llm.ops.train.LLMHYPPARAM_04_14` | 토큰 분포의 평탄화(smoothing) 정도 조절 계수  | Coefficient for smoothing token distribution | **Współczynnik wygładzania (smoothing) rozkładu tokenów** |
| `llm.ops.train.LLMHYPPARAM_04_16` | Generalized Jensen Shannon Divergence Loss의 보간계수( 0: Forward KL, 1 :Reverse KL)  | Interpolation coefficient for Generalized JSD Loss; 0 for Forward KL, 1 for Reverse KL | **Współczynnik interpolacji Generalized JSD Loss (0: Forward KL, 1: Reverse KL)** |
| `llm.ops.train.LLMHYPPARAM_04_19` | Cross Entropy Loss 가중치 | Weight for Cross Entropy Loss | **Waga Cross Entropy Loss** |
| `llm.ops.train.LLMHYPPARAM_04_21` | 보간계수로 0,1인 경우는 각각 base model, merge model과 동일 | Interpolation coefficient; 0 equals base model, 1 equals merge model | **Współczynnik interpolacji; 0 odpowiada modelowi base, 1 modelowi merge** |
| `llm.ops.train.LLMHYPPARAM_04_26` | weight 변화 유지 비율 | Ratio of weight changes to retain | **Udział zachowywanych zmian wag** |
| `llm.ops.train.LLMHYPPARAM_06_01` | 양자화 모델 생성에 적용할 정밀도 형식 | Precision format applied when generating a quantized model | **Format precyzji stosowany przy generowaniu modelu skwantyzowanego** |
| `lvm.ops.train.LVMHYPPARAM_01_8` | 학습을 진행할 때 각각의 가중치(weight)를 얼마나 업데이트할지 결정하는 하이퍼파라미터 | learning rate of Unet | **Learning rate sieci Unet** |
| `mdm.33.modelId` | 모델ID | Model ID | **ID modelu** |
| `model.label.detail` | 모델 상세 | Model Details | **Szczegóły modelu** |
| `msg.1139.msgNotAuthorized` | 권한이 없습니다. | Not authorized | **Brak uprawnień** |
| `msg.1146.msgTooManyJobs` | 워크플로에 대한 작업이 너무 많습니다.(제한 - PP:8/LL:5). | Too many jobs for workflow (Limit - PP:8/LL:5) | **Zbyt wiele zadań w workflow (limit - PP:8/LL:5)** |
| `msg.1152.msgNotConfiguredSMS` | 클러스터에 SMS 알림이 설정되지 않았습니다. | SMS notification is not configured for this cluster. | **Powiadomienia SMS nie są skonfigurowane dla tego klastra.** |
| `msg.1163.notExistTrigger` | 존재하지 않는 Trigger 입니다. | Trigger does not exists. | **Trigger nie istnieje.** |
| `msg.1167.missingFieldError` | analysisImage 필드를 찾을 수 없습니다 | Could not find analysisImage field | **Nie znaleziono pola analysisImage** |
| `msg.131.emailidreq` | {0}&nbsp;번째 이메일ID는 필수 입력 항목 입니다. | The {0}&nbsp;th email ID is a required entry. | **ID e-mail w wierszu {0}&nbsp;jest polem wymaganym.** |
| `msg.139.emailidrow` | {0}&nbsp;번째 ROW의 이메일 ID는 존재합니다. | The email ID of {0}&nbsp;th ROW exists. | **ID e-mail w wierszu {0}&nbsp;już istnieje.** |
| `msg.677.eforminc` | 이메일 형식이 맞지 않습니다. | Email format is incorrect. | **Format adresu e-mail jest nieprawidłowy.** |
| `msg.974.notfind` | 죄송합니다.<br>요청하신 페이지를 찾을 수 없습니다. | Sorry <br> The requested page could not be found. | **Przepraszamy.<br>Nie można znaleźć żądanej strony.** |
| `spm.38.awsInstType` | 인스턴스 타입 | INSTANCE TYPE | **TYP INSTANCJI** |
| `train.label.train` | 학습 | Train | **Trenowanie** |
| `user.batch.log.send.mail.skip` | 메일발송 Skip | Email Send Skip | **Pominięto wysyłanie e-mail** |
| `vision.1.labeling` | 라벨링 | Labeling | **Etykietowanie** |

## Giữ nguyên (16 dòng — tên kỹ thuật/placeholder, `en` = `pl` là đúng)

| DCTNR_CODE | ko | en = pl |
|---|---|---|
| `awx.builder.analysis.environment.custom.image.save.result` | {0}{1} | {0}{1} |
| `awx.builder.analysis.environment.image.save.result` | {0}{1} | {0}{1} |
| `awx.hub.observability.metering.excel.header.studioId` | Studio ID | Studio ID |
| `awx.hub.observability.metering.excel.summary.studioIdFilter` | Studio | Studio |
| `awx.hub.observability.metric.label.vllm` | {0} (vLLM) | {0} (vLLM) |
| `big.119.status` | 상태 | Status |
| `com.15.userid` | ID | ID |
| `common.label.model` | 모델 | Model |
| `dlp.1018.pod` | Pod | Pod |
| `dlp.132.lblk8sstatus` | 상태 | Status |
| `dlp.164.lblquotacpu` | CPU | CPU |
| `dlp.165.lblquotagpu` | GPU | GPU |
| `dlp.214.dashboardprocesscont004` | JOB | JOB |
| `llm.file.model` | 모델 | Model |
| `mdm.94.status` | 상태 | Status |
| `vision.label.defectblobNo` | Defect Blob No. | Defect Blob No. |

## Lệnh UPDATE (176 dòng)

```sql
SET NAMES utf8mb4;

UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Model wnioskowania [{0} v{1}] – atftDeployPhase zmieniono na: {2}', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.servicegateway.prodready.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Model wnioskowania [{0} v{1}] – atftDeployPhase zmieniono na: {2}', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.serving.prodready.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Model wnioskowania [{0} v{1}] – atftDeployPhase zmieniono na: {2}', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.stageserving.prodready.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Model wnioskowania [{0} v{1}] – atftDeployPhase zmieniono na: {2}', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.testserving.prodready.success' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Model główny został automatycznie potwierdzony.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.training.main.confirm.completed' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Model został automatycznie uaktualniony. ({0})', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'alert.message.training.model.auto.upgrade.completed' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Strona główna LG CNS', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'analysis.footer.homepage' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wymagane logowanie.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'analysis.quick.login' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Ustawiono domyślne porty obrazu analitycznego', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'analysis.start.portmapped' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Platforma', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.admin.platform' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Trwa kopiowanie.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.foundation.file.copy.in.progress' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Przekroczono limit czasu operacji.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.foundation.imgsave.err.timeout' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Brama jest już wyrejestrowana.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.agentgateway.error.external.alreadyDeregistered' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Istnieje już zarejestrowany vMCP.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.agentgateway.error.vmcp.duplicated' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Niewystarczające uprawnienia.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.artifact.deploy.error.auth' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nie znaleziono właściwości STUDIO_ADMIN_URL w klastrze {0}.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.endpoint.error.018' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'vMCP z zastosowanym uwierzytelnianiem nie są jeszcze obsługiwane.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.endpoint.error.023' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Klaster', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.gallery.excel.common.cluster' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Platforma', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.gallery.excel.common.platform' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Rejestrujący', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.gallery.excel.common.register' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Format {0} jest nieprawidłowy.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.gallery.mcp.err.004' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nie skonfigurowano URI kolektora. Sprawdź właściwość klastra INFER_COLLECTOR_URL_FROM_PORTAL w bazie danych.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.collector.err.config' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nie znaleziono wpisu na białej liście.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.externalai.access.err.notFound' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nie znaleziono dostawcy.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.externalai.provider.err.notFound' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Koszt', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.externalai.raw.col.cost' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Jednostka kosztu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.externalai.raw.col.costUnit' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nr pracownika', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.externalai.raw.col.empNo' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Model', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.externalai.raw.col.model' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Organizacja', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.externalai.raw.col.orgNm' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Dostawca', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.externalai.raw.col.provider' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Tokeny cache', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.externalai.raw.col.tokenCache' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Cel użycia', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.externalai.raw.col.usageCategory' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'E-mail', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.externalai.raw.col.userEmail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nieobsługiwany wymiar agregacji.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.externalai.usage.err.invalidDimension' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'ID agenta', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.header.agentId' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'ID przepływu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.header.flowId' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Udział tokenów wewnętrznych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.header.internalTokenRatio' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'ID modelu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.header.modelId' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Moduł', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.header.module' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'ID dostawcy', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.header.providerId' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Dostawca', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.header.providerName' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wewnętrzne', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.summary.callSourceInternal' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Klaster', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.summary.clusterFilter' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Kryteria', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.summary.criteriaFilter' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wygenerowano', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.summary.generatedAt' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Model', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.summary.modelIdFilter' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Moduł', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.summary.module' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Okres', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.summary.period' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Dostawca', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metering.excel.summary.providerFilter' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = '{0} ({1}) zbliża się do progu ({2}).', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metric.insight.approach' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = '{0} ({1}) przekroczył próg ({2}).', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metric.insight.exceed' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = '{0} gwałtownie wzrósł względem wartości bazowej od {1}.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metric.insight.token.surge' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Żądania na minutę', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.metric.label.rpm' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Pobieranie wykresu zostało przerwane.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.performance.err.graphInterrupted' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'attributeKey nie może przekraczać 200 znaków.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.trace.err.attributeKeyTooLong' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Zbyt wiele równoczesnych zapytań trace. Spróbuj ponownie za chwilę.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.trace.err.busy' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nie znaleziono dashboardu w Grafana.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.hub.observability.trace.err.dashboardNotFound' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Modyfikacja programu – weryfikacja/test', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.kl.chunker.process.modifyTest' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Modyfikacja programu – weryfikacja/test', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.kl.parser.process.modifyTest' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Rozpoczynanie {0}.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.kl.project.hist.stepStart' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nie znaleziono elementu Span. spanItemId={0}', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'awx.obs.span.item.notfound' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Status wykonania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'big.121.execstatus' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Godzina', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'big.327.hour' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Pierwszy modyfikujący', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.106.createuser' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nr', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.12.num' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Przynależność', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.13.affiliation' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Dział', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.14.department' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Tytuł', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.197.title' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Autor', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.198.writer' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Tak', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.34.yes' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.35.no' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Firma', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.38.Coname' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Minuta', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.387.min' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Język', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.483.lang' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Firma', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.5.company' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'E-mail', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.6.email' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Trenowanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.670.learn' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Kolejność', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.79.order' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Koszt', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.827.cost' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Trwa już zatrzymywanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'com.845.alreadystop' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'ANULUJ', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'common.label.cancel' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'POTWIERDŹ', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'common.label.confirm' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'DODAJ', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'common.label.create' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = '-- WYBIERZ --', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'common.label.defaultOption' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'USUŃ', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'common.label.delete' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'LISTA', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'common.label.list' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nr', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'common.label.no' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Strony', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'common.label.pages' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'wierszy', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'common.label.rows' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'wierszy na stronę', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'common.label.rowsPerPage' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'ZAPISZ', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'common.label.save' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'AKTUALIZUJ', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'common.label.update' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Wymagane MFA', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'configdesc.auth.mfa.required.yn' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Domyślny język dla użytkowników Keycloak', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'configdesc.keycloak.syncUser.default.locale' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Jeśli domyślna strona logowania nie jest używana, podaj adres URL osobnej strony logowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'configdesc.loginpage.custom.url' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Limit czasu Quartz Job', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'configdesc.quartz.job.timeout' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Twórca', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.103.registrant' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Twórca', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.135.lblcreationuser' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Pamięć', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.166.lblquotamemory' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'ID frameworka', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.18.anlyenvid' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nazwa frameworka', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.19.anlyenvnm' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Zakończono', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.209.lblendyn' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Przeznaczenie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.31.pupsimg' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Zatwierdzający', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.414.lblApprover' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Żądanie usunięcia instancji powiodło się. <br>Zakończenie może chwilę potrwać.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.414.msginstrequestsuccess' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Etap zatwierdzania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.417.lblAprvPhase' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Ostatnio modyfikował', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.8.lblfnmod' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'zatwierdzono', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.949.aprvreqtypefinish' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'zakończono', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.979.scheduleMailTypeFinish' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = '[envInfo] jest w stanie tworzenia statusCode.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.notifymgmt.msgSmsEnvNotify' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = '[envInfo] jest w stanie niezgodności instancji (typesNm).', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'dlp.notifymgmt.msgSmsInstInconNotify' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Bieżący status nie odpowiada {0}.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'err.14.status' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Trwa już zatrzymywanie.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'err.15.alreadyStop' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = '{0} jest zduplikowany.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'err.16.isDuplicated' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Zbyt wiele iteracji – wybierz maksymalnie 3.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'err.26.tooManyIter' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Brak uprawnień.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'err.6.notAuthorized' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nie znaleziono żądanego Personal Agent.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'err.personalagent.notFound' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Zmiana stanu niedozwolona w bieżącym stanie.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'err.personalagent.transition.conflict' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = '{0} nie jest prawidłowym adresem URL.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'errors.url' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'W tym klastrze istnieje już Route używający tego samego hosta.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'gateway.route.validation.duplicateHost' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nieprawidłowa wartość metadanych użytkownika.<br/>typ {0}', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'genkl.sportal.err.USER_META_TYPE_ERROR' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'ID agenta', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'gentext.aiservice.service.id' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Trwa potwierdzanie modelu dostrojonego.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'gentext.llmops.notyetConfirmftdmdl' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Metoda dostrajania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'gentext.llmops.train.tuningMethod' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Techniki trenowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'gentext.llmops.train.tuningTech' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Klucz', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'gentext.metering.label.key' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Dostawca', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'gentext.metering.label.provider' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nie znaleziono profilu GPU.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'gpuvirtual.err.profileNotFound' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Rozpoczynanie importu.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'impex.hist.import.running' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Żądanie wycofania modelu.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'inference.runhist.modelRollbackRequest' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Żądanie anulowania aktualizacji modelu.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'inference.runhist.modelUpgradeCancelRequest' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Proxy nie istnieje.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'inferproxy.message.noProxy' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Brak Flow json', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'llm.flow.create.notExistsFlow' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Flow nie istnieje.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'llm.flow.not.exist' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nie znaleziono żadnych MCP Tool.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'llm.mcpsettings.error.detail.notools' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Istnieje historia ponownego trenowania (adapter) z tym modelem jako modelem bazowym.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'llm.model.existsRetrain' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Istnieje model adaptera ponownie wytrenowany z tym modelem jako modelem bazowym.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'llm.model.existsRetrainModel' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Istnieje model adaptera wytrenowany z tym modelem jako modelem bazowym.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'llm.model.existstrainmodel' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Ten model adaptera został już scalony.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'llm.model.merge.alreadymerged' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Brak prawidłowego modelu.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'llm.model.notvalidmodel' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Poziom logowania Gunicorn (domyślnie: critical)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'llm.ops.infer.LLMINFPARAM_01_6' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Metoda używana do kwantyzacji wag', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'llm.ops.infer.LLMINFPARAM_04_9' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'ID ElasticSearch', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'llm.ops.infer.LLMINFPARAM_08_3' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Model Extraction - wykorzystanie GPU', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'llm.ops.infer.LLMINFPARAM_10_1' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Model Extraction - metoda używana do kwantyzacji wag', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'llm.ops.infer.LLMINFPARAM_10_5' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Model Layout - wykorzystanie GPU', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'llm.ops.infer.LLMINFPARAM_11_1' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Model Layout - metoda używana do kwantyzacji wag', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'llm.ops.infer.LLMINFPARAM_11_5' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Rank modułu sieci LoRA', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'llm.ops.train.LLMHYPPARAM_01_6' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Współczynnik dropout neuronów zapobiegający przeuczeniu sieci LoRA', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'llm.ops.train.LLMHYPPARAM_01_8' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'W trenowaniu rozproszonym stan optymalizatora, gradienty i parametry są replikowane, co powoduje wysokie zużycie pamięci. Zero stage 2 i 3 obsługują partycjonowanie części lub wszystkich z tych trzech elementów, zmniejszając zużycie pamięci.<br>- Zero Stage2: partycjonowanie stanu optymalizatora i gradientów<br>- Zero Stage3: partycjonowanie stanu optymalizatora, gradientów i parametrów', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'llm.ops.train.LLMHYPPARAM_02_16' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Łączna liczba zapisywanych checkpointów', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'llm.ops.train.LLMHYPPARAM_02_20' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Strategia zmiany learning rate', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'llm.ops.train.LLMHYPPARAM_02_6' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Loss używany do trenowania', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'llm.ops.train.LLMHYPPARAM_03_2' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Waga negative log likelihood loss dla odpowiedzi preferowanych', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'llm.ops.train.LLMHYPPARAM_04_09' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Współczynnik wygładzania (smoothing) rozkładu tokenów', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'llm.ops.train.LLMHYPPARAM_04_14' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Współczynnik interpolacji Generalized JSD Loss (0: Forward KL, 1: Reverse KL)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'llm.ops.train.LLMHYPPARAM_04_16' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Waga Cross Entropy Loss', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'llm.ops.train.LLMHYPPARAM_04_19' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Współczynnik interpolacji; 0 odpowiada modelowi base, 1 modelowi merge', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'llm.ops.train.LLMHYPPARAM_04_21' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Udział zachowywanych zmian wag', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'llm.ops.train.LLMHYPPARAM_04_26' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Format precyzji stosowany przy generowaniu modelu skwantyzowanego', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'llm.ops.train.LLMHYPPARAM_06_01' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Learning rate sieci Unet', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'lvm.ops.train.LVMHYPPARAM_01_8' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'ID modelu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'mdm.33.modelId' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Szczegóły modelu', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'model.label.detail' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Brak uprawnień', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'msg.1139.msgNotAuthorized' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Zbyt wiele zadań w workflow (limit - PP:8/LL:5)', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'msg.1146.msgTooManyJobs' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Powiadomienia SMS nie są skonfigurowane dla tego klastra.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'msg.1152.msgNotConfiguredSMS' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Trigger nie istnieje.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'msg.1163.notExistTrigger' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Nie znaleziono pola analysisImage', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'msg.1167.missingFieldError' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'ID e-mail w wierszu {0}&nbsp;jest polem wymaganym.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'msg.131.emailidreq' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'ID e-mail w wierszu {0}&nbsp;już istnieje.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'msg.139.emailidrow' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Format adresu e-mail jest nieprawidłowy.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'msg.677.eforminc' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Przepraszamy.<br>Nie można znaleźć żądanej strony.', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'msg.974.notfind' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'TYP INSTANCJI', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'spm.38.awsInstType' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Trenowanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'train.label.train' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Pominięto wysyłanie e-mail', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'user.batch.log.send.mail.skip' AND LANG = 'pl';
UPDATE tbl_dctnr_mgmt SET LABLE_NM = 'Etykietowanie', LAST_UPD_USER = '1000001', LAST_UPD_TIME = NOW() WHERE DCTNR_CODE = 'vision.1.labeling' AND LANG = 'pl';
```
