---
name: awxadmin-fix-ut
description: Viết mới / bổ sung Unit Test (JUnit 5 + Mockito) cho các class service backend admin-be của 1 sprint, đạt coverage ~100% cả line lẫn branch, rồi chạy test + xuất bảng coverage (Class/Method/Line/Branch) và commit message. Dùng khi user yêu cầu "fix ut", "update UT", "viết UT", "tăng coverage" cho sprint, hoặc đưa chuỗi `test --tests ...` lấy từ Run Configuration IntelliJ `admin-be [test]-ut-sprint-N`.
---

# Fix UT theo sprint (admin-be)

Mỗi sprint chạy 1 lần: xác định danh sách class → viết/bổ sung UT → chạy test → đo coverage → báo cáo. Repo: `C:\Users\R40369\Desktop\work\admin-be`.

## Bước 1 — Xác định phạm vi

**Input** (user đưa 1 trong 3, theo thứ tự ưu tiên):
1. Chuỗi `test --tests "..." --tests "..."` copy từ ô **Run** của Run Configuration IntelliJ `admin-be [test]-ut-sprint-N` (Run config → Edit…). Tách lấy từng FQCN sau `--tests`.
2. Danh sách class service cần cover.
3. Không đưa gì → tự suy ra từ `git diff` của sprint trên repo admin-be (các `*ServiceImpl` có thay đổi), **liệt kê và hỏi user xác nhận trước khi viết**.

Sprint number: lấy từ tên config (`ut-sprint-N`); nếu không có thì hỏi user (gợi ý = số lớn nhất trong các folder `sprint-[No]` tại `C:\Users\R40369\Desktop\work\cowork-admin-be\`). Output ghi vào `C:\Users\R40369\Desktop\work\cowork-admin-be\sprint-[No]\fix-ut\`.

**Map class:** test `XxxServiceImplTest` ↔ class chính `XxxServiceImpl`, cùng package dưới `src/test/java` / `src/main/java`. Với mỗi class, ghi nhận:
- Chưa có file test → **tạo mới**.
- Đã có test → **giữ nguyên test cũ**, chỉ bổ sung phần thiếu line/branch. Nếu test cũ đang fail hoặc quá rối (vd: vừa `MockitoExtension` vừa `openMocks`, mock static cả `DapNullUtil`, stub theo thứ tự) → báo user và xin phép trước khi viết lại.
- Class phát sinh thêm giữa chừng → thêm vào danh sách và **nhắc user thêm `--tests` tương ứng vào Run Configuration IntelliJ**.

## Bước 2 — Baseline

Chạy test hiện có + đo coverage ban đầu (Bước 5) cho các class đã có test, để báo user con số trước/sau. Class chưa có test → coverage 0%.

## Bước 3 — Viết UT: rule bắt buộc

**Mục tiêu**
- Coverage **~100% cả line lẫn branch** cho từng class chính.
- Số hàm test **vừa đủ**: không nhồi nhiều case vào 1 hàm, không tách vụn.

**Cách viết**
- `@ExtendWith(MockitoExtension.class)` + `@Mock` + `@InjectMocks`; style tham khảo `InferenceProxyServiceImplTest`. Chỉ thêm `@Spy ObjectMapper objectMapper = new ObjectMapper()` khi service cần parse JSON thật.
- Mỗi hàm test **1 hành vi**, tên dạng `method_condition_expectedResult` (vd `createStudioConnection_duplicateName_throwsBadRequest`).
- Logic dạng bảng (nhiều input → output, mapping trạng thái, validate nhiều field) → `@ParameterizedTest` + `@CsvSource` / `@MethodSource` / `@ValueSource` / `@NullAndEmptySource`. Mỗi dòng dữ liệu là 1 case riêng trong report.
- Mỗi test **tự stub** dữ liệu của mình: không dùng `thenReturn(a, b, c)` phụ thuộc thứ tự gọi, không dùng field state chung giữa các lần gọi. `lenient()` chỉ dùng cho helper stub dùng chung giữa nhiều test.
- Không thêm comment trong code; không thêm header VER/DATE/AUTHOR vào file test mới.
- Chỉ refactor phần mình viết; không đụng test cũ của người khác (trừ khi user đồng ý ở Bước 1).

**Nguyên tắc với code chính**
- **Không sửa main code.** Test assert đúng hành vi hiện tại.
- Thấy nghi là bug (NPE tiềm ẩn, status bị gói sai, validate lọt…) → **báo user**, không viết test "khóa" hành vi sai.
- Nhánh không thể chạy tới (method rỗng không ai gọi, catch không bao giờ xảy ra, `isEmpty()` sau `isNone()`, nhánh hash-collision của `switch(String)`, `log.isDebugEnabled` nếu không đổi level được) → chấp nhận bỏ qua, **liệt kê rõ dòng + lý do** trong báo cáo.

**Kỹ thuật đặc thù admin-be**
- Service dùng `KubernetesClient` / `CloudClient` / `ClusterManagerClient`: **mock static `EssentialSystemConfiguration` TRƯỚC** khi `mockStatic` các client đó, nếu không static initializer của `ClusterManagerClient` throw và làm hỏng class cho cả lượt chạy:
  ```java
  essentialConfig = mockStatic(EssentialSystemConfiguration.class);
  essentialConfig.when(() -> EssentialSystemConfiguration.getConfigByType(anyString(), any())).thenAnswer(inv -> inv.getArgument(1));
  kubernetesClient = mockStatic(KubernetesClient.class);
  ```
  Đóng theo thứ tự ngược lại trong `@AfterEach`.
- Static util (`CommonUtil`, `ApplicationConfiguration`) → `mockStatic`. Class bị `new` bên trong service (`AES256Util`…) → `mockConstruction` (stub bên trong bằng `lenient()`).
- `jakarta.persistence.Tuple` → mock bằng default answer, **không** stub `when()` lồng trong `thenReturn(...)` (gây `UnfinishedStubbingException`):
  ```java
  private static Tuple tuple(Map<String, Object> values) {
      return mock(Tuple.class, inv -> inv.getArguments().length == 1 && inv.getArgument(0) instanceof String key ? values.get(key) : null);
  }
  ```
- Freemarker template trong service → gọi `service.initFreemarkerConfig()` ở `@BeforeEach` để render template thật.
- Log debug branch → `Configurator.setLevel(Xxx.class.getName(), Level.DEBUG)` rồi trả về `Level.INFO` trong `finally`.
- `ReflectionTestUtils.invokeMethod` chỉ dùng khi private method không thể chạy tới qua public API.
- Stub gọi với nhiều bộ tham số khác nhau trong cùng test → `lenient()` hoặc `thenAnswer` theo tham số, tránh `PotentialStubbingProblem`.

## Bước 4 — Chạy test

Được phép chạy `gradle test` trong skill này (ngoại lệ của rule "không build admin-be"): đây là lệnh user đưa để verify coverage, không phải build. **Không chạy `gradle build`/`clean`.**

Repo thiếu `gradle/wrapper/gradle-wrapper.jar` nên `gradlew.bat` không chạy được — script tự tìm Gradle đúng version (đọc từ `gradle-wrapper.properties`) trong `%USERPROFILE%\.gradle\wrapper\dists` mà IntelliJ đã tải (Gradle JVM = corretto-17). Chạy qua PowerShell, nên `run_in_background` vì mất ~1.5–2 phút:

```powershell
& "<skill-root>\scripts\run-ut.ps1" `
  -Tests "com.lgcns...XxxServiceImplTest","com.lgcns...YyyServiceImplTest" `
  -LogFile "C:\Users\R40369\Desktop\work\cowork-admin-be\sprint-[No]\fix-ut\ut.log"
```

- Lỗi compile kiểu `package ... does not exist` cho cả package nằm sẵn trong repo → do incremental compile của Gradle lệch với `target/` của IntelliJ → chạy lại với `-RerunTasks`.
- `build.gradle` có `ignoreFailures(true)` nên EXIT=0 không có nghĩa là pass → luôn đọc kết quả ở Bước 5.
- Không sửa file test trong lúc Gradle đang compile.

## Bước 5 — Đo coverage & sửa

```bash
"C:/Users/R40369/.jdks/corretto-17.0.17/bin/java.exe" "<skill-root>/scripts/Coverage.java" \
  --classes "XxxServiceImpl,YyyServiceImpl" \
  --csv "C:/Users/R40369/Desktop/work/cowork-admin-be/sprint-[No]/fix-ut/coverage.csv" \
  --md "C:/Users/R40369/Desktop/work/cowork-admin-be/sprint-[No]/fix-ut/coverage.md" \
  --verbose
```

In ra bảng `Element | Class, % | Method, % | Line, % | Branch, %` (format giống cửa sổ Coverage của IntelliJ, `% (covered/total)`), danh sách `missed lines` / `missed branches` (dạng `dòng(thiếu/tổng)`) cho từng class, class không có trong report, và test fail kèm message. `jacoco.xml` chỉ chứa dữ liệu của lần chạy gần nhất → luôn chạy đủ danh sách test trước khi đo.

Lặp Bước 3 → 5 đến khi: 0 test fail và phần còn thiếu chỉ là nhánh không thể chạy tới.

## Bước 6 — Báo cáo cho user

1. Bảng coverage cuối (từ `coverage.md`) + đường dẫn `coverage.csv`.
2. Danh sách file test tạo mới / viết lại / bổ sung, số hàm `@Test` + `@ParameterizedTest` mỗi file.
3. Dòng/nhánh còn thiếu + lý do không cover được.
4. Nghi vấn bug trong main code (nếu có), kèm link `file:line`.
5. Nhắc: số liệu là JaCoCo; IntelliJ "Run with Coverage" có thể lệch — cột Method (JaCoCo đếm cả lambda), cột Branch (IntelliJ đếm cả nhánh compiler sinh cho `switch(String)` nên thấp hơn, vd 90% vs 98.9%). Tỷ lệ Line gần như trùng.
6. Commit message ngắn 1 dòng, liệt kê class (không tự commit trừ khi user yêu cầu):
   ```
   test: add/update UT for sprint-[No] services (Xxx, Yyy, Zzz)
   ```
