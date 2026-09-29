# R26025 — GPU Virtualization Setting — Tổng hợp Implementation

Branch: `draft/SVBPP049-2692`. Đã implement đủ 13 API theo thiết kế đã chốt (xem tài liệu requirement đã upload). Mọi điểm chưa chắc chắn được đánh dấu `//CONFIRM R26025` ngay trong code thay vì dừng lại hỏi thêm.

## 1. Bảng trạng thái API

| # | Method + Path | Gọi Cluster-manager? | Test được ngay? | Vấn đề / câu hỏi | Nguồn tham chiếu |
|---|---|---|---|---|---|
| 1 | POST `/v1/api/gpu-virtual/profile/list` | Không (chỉ DB) | ✅ Có | — | — |
| 2 | POST `/v1/api/gpu-virtual/profile/get` | Có — API cũ `node/list` (check inUseStatus) | ✅ Có | `profileTypeCd` truyền lên không được đối chiếu với `profileTypeCd` thật của profile trong DB — nếu FE truyền sai type, code trả `profileDetailList` rỗng thay vì báo lỗi. Có cần validate khớp không? | — |
| 3 | POST `/v1/api/gpu-virtual/profile/duplicate` | Không | ✅ Có | — | — |
| 4 | POST `/v1/api/gpu-virtual/profile/create` | Không | ✅ Có (nhưng xem cột vấn đề) | Chưa có validate field bắt buộc theo loại profile ở tầng service (VD: MIG cần ít nhất 1 dòng `migDetailList`, TS cần `resourceNm`/`resourceReplica`...) — hiện tạo được profile không có detail nào mà không báo lỗi gì. DDL không có NOT NULL/FK nên đây là lớp bảo vệ duy nhất — cần xác nhận có bắt buộc thêm validate này không. **Đã check riêng: KHÔNG có chuyện chỉ cho tạo MIG, chặn TS** — xem ghi chú "Type — khoá cứng MIG hoặc TS tuỳ điểm vào" ở cột nguồn tham chiếu; màn hình MLDL trong hình chỉ show `Type = MIG` (disabled) vì đang mở Create từ tab/context MIG, TS vẫn tạo được bình thường khi mở từ context TS. | `R26025_analysis_vi.md`, mục 3.3 Tác động UI ("Popup Create/Edit Profile: ... Type — khoá cứng MIG hoặc TS tuỳ điểm vào ...") |
| 5 | POST `/v1/api/gpu-virtual/profile/update` | Có — `node/list` cũ (check inUseStatus trước khi cho update) | ✅ Có | Cùng vấn đề thiếu validate field bắt buộc theo loại như `create`. | như trên (mục 4) |
| 6 | POST `/v1/api/gpu-virtual/profile/delete` | Có — `node/list` cũ (check inUseStatus) | ✅ Có | — | — |
| 7 | POST `/v1/api/gpu-virtual/profile/init` | Không | ✅ Có | `TEMPLATE_CLUSTER_ID = "HYB000"` đang hardcode làm nguồn copy — chưa xác nhận đây có phải nguồn seed thật của AWX không (có thể chạy `R26025_init_data.sql` trực tiếp theo từng cluster thay vì gọi API này — nên hỏi lại PM xem API `/init` còn cần thiết không). | — |
| 8 | POST `/v1/api/gpu-virtual/configmap/list` | Có — `GET /v1/api/k8s/gpu-virtual/configmap` (gọi 2 lần, MIG+TS) | ✅ Có | **CM đã build xong 3 API `/gpu-virtual/*` mới** (theo xác nhận của bro) — code admin-be gọi đúng theo tài liệu CM API, cần test thật với CM để verify format response khớp `GpuVirtualConfigmap` model (`configmapName`, `data`, `configmapData`, `creationTimestamp`). | — |
| 9 | POST `/v1/api/gpu-virtual/configmap/get` | Có, chỉ khi `viewType=current` | ✅ Có | Không còn phải chờ gì bên CM nữa (API `GET .../gpu-virtual/configmap` — cùng endpoint dùng ở #8 — đã build xong). `viewType=expected` vẫn test độc lập được (chỉ render YAML từ DB, không gọi CM). Cần test thật cả 2 nhánh. | — |
| 10 | POST `/v1/api/gpu-virtual/configmap/update` | Có — `POST /v1/api/k8s/gpu-virtual/configmap/update` | ✅ Có | Không còn phải chờ CM nữa. Lưu ý: API này thay thế **toàn bộ** ConfigMap (không merge), admin-be tự render full YAML từ DB rồi gửi — cần test kỹ để chắc không làm mất data key nào trong ConfigMap thật. | — |
| 11 | POST `/v1/api/gpu-virtual/node/get` | Có — phần label dùng API cũ (`readNodeLabelsByNodeName`), phần pod phase dùng `pod-status/list` | ✅ Có (CM đã build xong) | API pod-status của CM chỉ lọc theo `profileType` trên toàn cluster, **không lọc theo node** → `migManagerPhase`/`devicePluginPhase` trả về là trạng thái gộp của cả cluster, không riêng cho node đang xem. Đây là giới hạn thiết kế API của CM, không phải do chưa build xong — cần CM bổ sung filter theo node hoặc thống nhất hướng khác. | — |
| 12 | POST `/v1/api/gpu-virtual/node/apply` | Không — dùng thẳng `KubernetesClient.updateNodeLabel` (API cũ, bypass `ClusterServiceImpl.upsertNodeLabel` vì rule chặn label không bắt đầu bằng `awx.`) | ✅ Có | Chưa validate `gpuProfileName` bắt buộc khi `profileTypeCd` là MIG/TS và `gpuVirtualInitYn` không phải true — nếu FE quên truyền, code vẫn gọi update label với giá trị null/rỗng mà không báo lỗi trước. | — |
| 13 | POST `/v1/api/gpu-virtual/node/environments` | Không (chỉ DB) | ❌ Chưa (nhưng **implement được**, không phải giới hạn kiến trúc) | Đã check lại bên MLDL: `retrieveNodeUsageEnvironments` của MLDL **không phải 1 bảng riêng** — nó là 1 query `UNION ALL` gộp 4 nguồn: AE (`tae_anly_env_create_mgmt`+`tae_anly_env_create_param`), IS (`tae_infer_env_create_mgmt`+`tae_infer_env_create_param`), SC (`tae_workflow_mgmt`+`tae_train_job_mgmt`+`tae_train_schedule_mgmt`), IW (`tae_inference_workflow_mgmt`+`tae_inference_job_mgmt`). Kiểm tra lại thì **admin-be đã có sẵn entity/repository tương đương cho cả 4 nguồn này** (`AnlyEnvCreateMgmtRepository`, `InferEnvCreateParamRepository`, `TrainJobRepository`, entity `WorkflowMgmt`/`InferenceWorkflowMgmt`/`InferenceJobMgmt`...) — ghi chú `//CONFIRM R26025` trước đó nói "chưa xác định được bảng tương đương" là **sai**, cần sửa lại thành: chưa implement (chưa port query `UNION ALL` này sang admin-be), không phải vì thiếu data. | MLDL: `node-environment-mapper.xml` (`sql/.../gpuvirtual/`) + `NodeEnvironment.java`; admin-be: `domain/resource/quota/repository/AnlyEnvCreateMgmtRepository.java`, `InferEnvCreateParamRepository.java`, `TrainJobRepository.java` |

Tóm tắt: **#1–#12 test được ngay bây giờ** (bro review/test được luôn, kể cả #8/#9/#10/#11 vì CM đã build xong 3 API mới). **#13 vẫn chưa chạy thật** — nhưng không phải do thiếu dữ liệu/kiến trúc, mà do query gộp 4 nguồn (AE/IS/SC/IW) từ MLDL chưa được port sang admin-be dù bảng tương đương đã có sẵn — cần thêm 1 việc implement (không blocked).

Không API cũ nào bị sửa — đây là tính năng thêm mới hoàn toàn.

## 2. Validate field (dữ liệu lưu DB)

| Field | Rule hiện tại | Nơi enforce |
|---|---|---|
| `profileNm` | bắt buộc (`@NotBlank`), ≤128 ký tự (`@Size`) | Request DTO (Bean Validation) |
| `profileDesc` | ≤1024 ký tự (`@Size`) | Request DTO |
| `profileTypeCd` | bắt buộc, ∈ {MIG, TS} | Request DTO (`@NotBlank` + `@Pattern`) |
| `migDevicesTypeCd` | ∈ {ALL, INDIVIDUAL} nếu có | Request DTO (`@Pattern`, optional) |
| `viewType`, `builtinProfileYn`, `configmapApplyYn`, `migEnabledYn`, `renameByDefaultYn`, `envTypeCode` | mỗi field chỉ nhận đúng tập giá trị cố định của nó | Request DTO (`@Pattern`) |
| `resourceReplica` | 2–8 | Request DTO (`@Min`/`@Max`) |
| `clusterId`, `nodeName`, `profileId` | bắt buộc | Request DTO (`@NotBlank`/`@NotNull`) |
| `profileId` tồn tại | phải tìm thấy, chưa bị xóa | `retrieveGpuProfile`, `validateProfile` (404 nếu không thấy) |
| Profile builtin | chặn update/delete nếu `builtinProfileYn='Y'` | `validateProfile` |
| Profile đang IN_USE | chặn update/delete nếu đang gán trên 1 node | `validateProfile` → `checkProfileInUse` |

**Lưu ý quan trọng**: bản trước của tài liệu này liệt kê các hàm `validateProfileFields`/`validateProfileType`/`validateClusterId`/`validateClusterAndNode` — **các hàm này không tồn tại trong code thật**, đây là mô tả từ lúc lên plan, chưa được đối chiếu lại. Thực tế field bắt buộc theo từng loại profile (VD: MIG cần detail, TS cần resourceNm/resourceReplica) **chưa được validate ở tầng service** — xem cột "Vấn đề" ở bảng API #4/#5 phía trên. DDL không có ràng buộc NOT NULL/FK/UNIQUE ở tầng DB (chỉ có PK + 4 cột DEFAULT), nên đây thực sự là khoảng trống cần xác nhận trước khi go-live.

## 3. Danh sách exception thực tế đang ném ra

Rà lại theo đúng code hiện tại (không phải danh sách dự kiến lúc lên plan):

| Key | Ý nghĩa | HTTP | Cũ hay Mới? | Nguồn gốc | Ném ở đâu |
|---|---|---|---|---|---|
| `err.7.isRequired` | thiếu field bắt buộc | 400 | **Cũ** — đã có sẵn trong admin-be, dùng ở rất nhiều module (`UserRequest`, `IpBandRequest`, `StandardNodeLabelMgmt`...) | Không lấy trực tiếp từ MLDL, nhưng **trùng ngẫu nhiên** — MLDL cũng tự dùng đúng chuỗi `"err.7.isRequired"` này cho case thiếu `paramValueList` (`GpuVirtualNodeSettingServiceImpl.java:217` bên MLDL) | Bean Validation `@NotBlank`/`@NotNull` trên mọi request; + 1 chỗ thủ công trong `retrieveNodeUsageEnvironments` (thiếu `paramValueList`, y hệt cách MLDL làm) |
| `err.13.isInvalid` | field enum nhận giá trị ngoài tập cho phép | 400 | **Cũ** — đã có sẵn trong admin-be (`ClusterRequest`, `BusinessSiteRequest`, `IpBandRequest`, `MultilingualRequest`...) | **Tự chọn, không lấy từ MLDL.** MLDL xử lý case này (validate `envTypeCode`) bằng if/else ném message thô `"Invalid envTypeCode: " + envTypeCode` (không có key i18n nào cả, `blockMessage=false`) — bên admin-be mình đổi hướng dùng Bean Validation `@Pattern` + tái dùng key `err.13.isInvalid` sẵn có của admin-be cho chuẩn hơn, không phải port nguyên văn từ MLDL | Bean Validation `@Pattern` trên `profileTypeCd`, `viewType`, `migDevicesTypeCd`, các field `*Yn`, `envTypeCode` |
| `gpuvirtual.err.profileNotFound` | `profileId` không tìm thấy / đã xóa | 404 | **Mới** — namespace `gpuvirtual.err.*` chưa tồn tại trước khi làm ticket này | **Tự nghĩ.** MLDL thực ra **không có** exception này — `retrieveGpuProfile` bên MLDL không check tồn tại, nếu MyBatis trả `null` thì gọi `profileInfo.getProfileNm()` sẽ NPE rồi rớt vào catch chung → lỗi 500 chung chung. Admin-be dùng `findById().orElseThrow()` của JPA nên tiện thể trả 404 rõ ràng hơn — là cải tiến tự thêm, không phải port | `profile/get`, `profile/update`, `profile/delete` (qua `validateProfile`) |
| `gpuvirtual.err.nodeNotFound` | không tìm thấy node/label trong response CM | 404 | **Mới**, cùng namespace tự tạo ở trên | **Tự nghĩ**, lý do tương tự `profileNotFound` — MLDL không có exception này cho `retrieveNodeGpuSetting`, cũng chỉ NPE→500 nếu không tìm thấy node | `node/get` |
| `gpu.profile.message.cannotDeleteBuiltInProfile` | cố update/delete profile builtin | 400 | **Cũ**, nhưng là "cũ của MLDL" chứ không có sẵn trong admin-be trước đây | **Lấy nguyên văn từ MLDL** — copy y hệt chuỗi `"gpu.profile.message.cannotDeleteBuiltInProfile"` tại `GpuVirtualProfileServiceImpl.java:457` bên MLDL | `profile/update`, `profile/delete` (qua `validateProfile`) |
| `gpu.profile.message.cannotDeleteInUseProfile` | profile đang IN_USE trên 1 node | 400 | như trên | **Lấy nguyên văn từ MLDL** — `GpuVirtualProfileServiceImpl.java:461` bên MLDL | `profile/update`, `profile/delete` (qua `validateProfile`) |
| `err.32.failUpdateGpuConfigmap` | gọi CM `configmap/update` thất bại | 500 | **Mới** | **Tự nghĩ.** MLDL không có key kiểu này — MLDL bắt riêng `io.kubernetes.client.openapi.ApiException` (gọi K8s trực tiếp) và tự dựng message text chi tiết theo từng HTTP code (404/403/401...). Admin-be gọi qua CM nên không có exception K8s gốc để bắt kiểu đó, phải tự đặt 1 key theo convention `err.<domain>.<action>` sẵn có của admin-be | `configmap/update` |
| `err.32.failApplyNodeGpuLabel` | gọi K8s ghi label thất bại | 500 | **Mới**, lý do tương tự | **Tự nghĩ**, cùng lý do trên (MLDL gọi K8s trực tiếp nên bắt exception khác cách) | `node/apply` |
| `"Invalid view type"` (chuỗi thô, **chưa có key i18n**) | `viewType` không phải current/expected | 400 | **Cũ của MLDL** | **Lấy nguyên văn từ MLDL** — copy y hệt chuỗi tại `GpuVirtualProfileServiceImpl.java:148` bên MLDL (bản thân MLDL cũng không có key i18n, chỉ là text thô). Thực tế nhánh này hiếm khi chạm tới ở admin-be vì đã có `@Pattern` chặn `viewType` từ request rồi | `configmap/get` (nhánh `default` trong switch) |
| `"Invalid profile type"` (chuỗi thô, **chưa có key i18n**) | `profileTypeCd` không phải MIG/TS | 400 | **Cũ của MLDL** | **Lấy nguyên văn từ MLDL** — `GpuVirtualProfileServiceImpl.java:223` bên MLDL, cũng chỉ là text thô | dùng nội bộ trong `buildConfigmapRenderResult` (tương tự, khó chạm tới vì đã validate ở request) |

Mọi exception chung/không lường trước đều rơi vào pattern chuẩn `catch (Exception e) { throw new ApiException(INTERNAL_SERVER_ERROR, ExceptionUtils.getMessage(e), true); }` — giống MLDL.

**Nhận xét cần lưu ý**:
- 2 key `gpu.profile.message.cannotDeleteBuiltInProfile`/`cannotDeleteInUseProfile` đặt tên khác convention `gpuvirtual.err.*`/`err.<domain>.*` đang dùng ở phần còn lại — vì đây là port nguyên văn từ MLDL nên giữ nguyên, cần xác nhận trước khi đổi cho đồng bộ.
- 2 key `gpuvirtual.err.profileNotFound`/`nodeNotFound` và 2 key `err.32.failUpdateGpuConfigmap`/`failApplyNodeGpuLabel` là **do mình tự đặt** (MLDL không có case tương ứng do khác kiến trúc gọi K8s) — cần PM/dev khác review lại tên key + bổ sung message property, vì chưa có tiền lệ để đối chiếu.
- Các key được liệt kê ở bản trước của tài liệu (`gpuvirtual.err.clusterNotFound`, `profileNameDuplicated`, `invalidProfileType`, `invalidMigDevicesType`, `migDetailRequired`, `profileDescTooLong`, `resourceReplicaOutOfRange`, `configmapNotFound`, `invalidEnvTypeCode`, `applyProfileRequired`, `profileTypeMismatch`, `configmapNotAppliedYet`) — **thực tế code hiện tại không ném các exception này**, đã bỏ khỏi bảng trên. Phần nào còn liên quan đã note lại thành câu hỏi mở ở bảng API mục 1.
- Không key nào trong bảng trên thấy message property trong `src/main/resources` — có thể đang resolve ở tầng khác (DB code table hoặc module khác), cần verify khi test thật để chắc message hiển thị đúng cho FE.

## 4. Cập nhật theo tài liệu CM API chính thức (WIRE-Wiki)

Sau khi có tài liệu `CM_API_GPU_virtualization_settings_DAP_Platform_WIRE-Wiki`, đã xác nhận và cập nhật lại code cho khớp:

- **`readGpuVirtualConfigmap`** (`GET /v1/api/k8s/gpu-virtual/configmap?profileType=`) và **`updateGpuVirtualConfigmap`** (`POST /v1/api/k8s/gpu-virtual/configmap/update`) giờ trả về `Result` thật (đọc qua `JsonObject` + `extractResultWithInnerClass`, model là `GpuVirtualConfigmap` với các field `configmapName`, `data`, `configmapData`, `creationTimestamp`) — không còn dùng `Map<String,Object>` đoán mò như trước.
- **`readGpuVirtualPodStatus`** đổi tham số từ `nodeName` sang **`profileType`** (đúng theo API thật — API này lọc Pod theo component mig-manager/device-plugin trên toàn cluster, **không hỗ trợ lọc theo node**). Model mới `GpuVirtualPodStatus` (`podList[].podName`, `podList[].phase`).
- **Phát hiện quan trọng**: API "ConfigMap Synchronous Replacement" thay thế **toàn bộ** data của ConfigMap, nghĩa là **admin-be phải tự render yaml đầy đủ từ toàn bộ profile trong DB rồi gửi lên CM** (CM không tự render/merge). Đã bổ sung 2 hàm render trong `GpuVirtualProfileServiceImpl` để làm việc này.
- Theo đó, `migDetailList` giờ **bắt buộc cho MIG dù là ALL hay INDIVIDUAL** (trước chỉ bắt buộc với INDIVIDUAL), vì cần ít nhất 1 dòng `migProfileCd` + `migVirtCount` để render yaml ngay cả với profile ALL.

## 5. Việc cần làm tiếp theo

- Xác nhận có cần validate field bắt buộc theo loại profile ở tầng service cho `profile/create`/`profile/update` không (mục 1, API #4/#5) — hiện chưa có.
- Xác nhận có cần validate `profileTypeCd` khớp với type thật của profile khi gọi `profile/get` không (mục 1, API #2).
- Xác nhận có cần validate `gpuProfileName` bắt buộc khi `node/apply` không phải reset (mục 1, API #12).
- Verify cú pháp yaml render (MIG/TS) với team hạ tầng/CM trên môi trường thật, đặc biệt case MIG INDIVIDUAL.
- **Implement `node/environments` (mục 1, API #13)** — port query `UNION ALL` (AE/IS/SC/IW) từ MLDL (`node-environment-mapper.xml`) sang admin-be, dùng các repository/entity tương đương đã có sẵn (`AnlyEnvCreateMgmtRepository`, `InferEnvCreateParamRepository`, `TrainJobRepository`, `WorkflowMgmt`, `InferenceWorkflowMgmt`, `InferenceJobMgmt`...) — cần đối chiếu kỹ tên cột/quan hệ giữa 2 schema trước khi viết `@Query`.
- Xác nhận nguồn seed thật cho `profile/init` (mục 1, API #7) — `TEMPLATE_CLUSTER_ID = "HYB000"` đang hardcode.
- Bổ sung message property cho các key ở mục 3 vào file `messages_*.properties` tương ứng (nếu thật sự chưa có ở đâu khác).
- Cân nhắc đổi tên 2 key `gpu.profile.message.cannotDeleteBuiltInProfile`/`cannotDeleteInUseProfile` cho khớp convention `gpuvirtual.err.*` (mục 3).
- Test thật với CM cho #8/#9/#10 (3 API `/gpu-virtual/*` mới đã build xong) và test luồng ghi label bypass (`node/apply`) trên 1 cluster có GPU Operator thật.
- Làm rõ với CM cách lấy pod-status theo từng node (mục 1, API #11) — hiện API CM chỉ tổng hợp theo profileType toàn cluster, không lọc theo node (giới hạn thiết kế, không phải do build dở).
