# Thread, Platform Thread, Virtual Thread trong Java

---

## Mở đầu — câu chuyện sẽ đi qua

Tài liệu này đi theo 1 mạch duy nhất, từ dưới lên:

1. **Phần cứng** — CPU thật ra làm gì, và vì sao gọi I/O lại khiến CPU "rảnh" (phần 1).
2. **Vấn đề** — vì sao 1 luồng xử lý không đủ, và thread sinh ra để giải quyết, kéo theo vấn đề mới (race condition) (phần 2).
3. **3 tầng thread** trong Java và quan hệ mapping giữa chúng với OS, với CPU (phần 3-4).
4. **Cơ chế scheduler** — run queue, time-slice, các trạng thái thread và điều kiện để được chạy (phần 5-6).
5. **Virtual Thread** — ra đời để giải bài toán gì, hoạt động khác Platform Thread thế nào khi gặp I/O/CPU-bound, và cái giá phải trả (pinning) (phần 7-11).
6. **Đặt cạnh mô hình khác** (Go Goroutine) để thấy VT đứng ở đâu trong bức tranh chung (phần 12).
7. **Áp dụng thực tế** vào Spring Boot — từ Tomcat pool, `@Async`, `CompletableFuture`, đến bật Virtual Thread (phần 13-14).
8. **Tổng kết** — chốt lại toàn bộ câu chuyện bằng 1 bảng so sánh và checklist hành động (phần 15).

Mỗi phần sau dùng lại khái niệm của phần trước — đọc theo thứ tự sẽ thấy mỗi thành phần (`synchronized`, `ReentrantLock`, carrier, scheduler...) đều **sinh ra để giải quyết 1 vấn đề cụ thể** do phần trước để lại, không phải kiến thức rời rạc.

---

## 1. Nền tảng: CPU, Core, Instruction, Syscall — vì sao "I/O làm CPU rảnh"

*Mở:* Trước khi nói về thread, phải hiểu CPU thực sự làm gì và vì sao "chờ I/O" lại khiến CPU "rảnh" — đây là viên gạch đầu tiên cho mọi lý luận phía sau.

Phần này trả lời câu hỏi gốc: **khi code gọi 1 hàm đọc file/network, vì sao CPU lại "ngồi không"?** Phải hiểu cái này trước, mọi thứ về thread/scheduler phía sau mới có nghĩa.

### 1.1. CPU Core là gì — Physical vs Logical

```
CPU Core = đơn vị PHYSICAL (silicon thật) — có ALU, registers, thực thi instruction.
Máy 4-core = 4 đơn vị thực thi vật lý, chạy được tối đa 4 instruction-stream cùng lúc thật sự.

(Hyper-threading/SMT: 1 core vật lý "giả vờ" thành 2 logical core —
 chia sẻ ALU nhưng có register set riêng. Không cần đi sâu, chỉ cần biết
 "logical core" ở đây là khái niệm CPU-level, KHÁC với "logical" của
 OS thread/Java thread mà mình sẽ nói sau.)
```

→ Trong toàn bộ tài liệu này, **"CPU Core" = physical (hoặc logical-core do SMT, nhưng vẫn là tài nguyên phần cứng thật, độc lập, đếm được)**. Đây là tài nguyên **hữu hạn và là cái duy nhất "thực thi" instruction**.

### 1.2. CPU chỉ biết làm 1 việc: chạy instruction theo địa chỉ trong register PC

```
CPU loop (vi mô, lặp vô tận khi máy còn chạy):
  1. Đọc instruction tại địa chỉ PC (Program Counter)
  2. Decode + Execute instruction đó
  3. PC += 1 (hoặc nhảy tới địa chỉ khác nếu là lệnh jump/call)
  → lặp lại
```

CPU **không có khái niệm "chờ"** — nó luôn chạy instruction nào đang nằm ở PC, **mỗi cycle đều làm việc** (hoặc thực thi lệnh, hoặc... thực thi lệnh "không làm gì" nếu được bảo làm vậy).

### 1.3. I/O — vì sao chậm hơn CPU hàng nghìn-triệu lần

```
CPU thực thi 1 instruction:        ~0.3 nanosecond  (3GHz)
RAM access:                        ~100 nanosecond   (~300x CPU)
SSD read:                          ~100 microsecond  (~300,000x CPU)
HDD seek:                          ~10 millisecond   (~30,000,000x CPU)
Network round-trip (same DC):      ~0.5 millisecond
Network round-trip (internet):     ~50-200 millisecond
```

Khi code gọi `socket.read()` hay `file.read()`, CPU **không tự đi đọc disk/network** — nó **ra lệnh cho thiết bị ngoại vi** (disk controller, NIC) làm việc đó, rồi... CPU rảnh, vì disk/NIC cần hàng nghìn-triệu cycle CPU để hoàn thành.

→ **Đây chính là gốc rễ của "I/O làm CPU rảnh":** không phải CPU "chờ", mà là **CPU đã giao việc xong và không còn instruction nào liên quan đến request đó để chạy tiếp** — cho đến khi thiết bị báo "xong" (qua interrupt).

### 1.4. Syscall — cách 1 chương trình "yêu cầu" CPU làm I/O

Code Java (user space) **không thể** trực tiếp điều khiển disk/NIC — phần cứng chỉ cho **kernel (OS)** quyền đó (privilege level). Vì vậy:

```
Java code: socket.read(buffer)
       ↓ (JNI, native call)
   read() syscall
       ↓ (CPU chuyển từ user mode → kernel mode, 1 instruction đặc biệt "trap"/"syscall")
   Kernel code chạy (VẪN TRÊN CÙNG CORE):
       - kiểm tra data đã có trong buffer kernel chưa?
       - chưa có → ra lệnh cho NIC/disk controller bắt đầu nhận data (DMA)
       - đánh dấu thread hiện tại "Sleeping", gắn vào wait queue của thiết bị
       - gọi scheduler: "chọn thread khác cho core này"
       ↓
   Core bắt đầu chạy thread KHÁC (nếu có trong run queue)
   hoặc chạy "idle task" (nếu run queue rỗng — core thực sự "rảnh")
       ↓
   ... [thời gian trôi qua, NIC/disk làm việc độc lập, không cần CPU] ...
       ↓
   NIC/disk hoàn thành → gửi INTERRUPT tới CPU
       ↓
   CPU (core nào nhận interrupt) tạm dừng việc đang làm,
   chạy interrupt handler của kernel:
       - copy data từ device buffer vào kernel buffer
       - đánh dấu thread đang chờ (ban đầu) → "Ready", đưa vào run queue
       ↓
   Scheduler (lần chọn tiếp theo) có thể chọn lại thread đó
```

**3 điểm mấu chốt cần nhớ:**

1. **Syscall KHÔNG tạo ra 1 "luồng xử lý song song" nào cả** — nó chạy ngay trên core hiện tại, chỉ là chuyển từ user mode sang kernel mode (1 core, 1 instruction stream, đổi "ngữ cảnh quyền hạn").
2. **"CPU rảnh" nghĩa là: core đó không còn instruction nào của thread/process này để chạy** → kernel chuyển sang chạy instruction của thread khác (hoặc idle). Core **vẫn liên tục chạy instruction mỗi cycle** — chỉ là instruction của **ai khác**, hoặc của "idle loop".
3. **Việc I/O thực sự (đọc disk, gửi/nhận qua NIC) do thiết bị ngoại vi làm, KHÔNG tốn CPU cycle** — CPU chỉ tốn 1 chút thời gian ở (a) lúc gọi syscall để "ra lệnh", và (b) lúc xử lý interrupt khi xong.

### 1.5. Sơ đồ tổng — vì sao "1 PT block I/O thì core đó rảnh, nhưng máy vẫn chạy việc khác"

```
┌─────────────────────────────────────────────────────────────┐
│ CPU Core (physical)                                            │
│   - Luôn chạy instruction mỗi cycle (không "đứng im" bao giờ)  │
│   - Chỉ có thể chạy 1 instruction-stream tại 1 thời điểm       │
└─────────────────────────────────────────────────────────────┘
        ▲
        │ instruction stream = thread đang được mount
        │
┌───────┴────────────────────────────────────────────────────┐
│ Kernel scheduler chọn THREAD nào "cấp" instruction cho core   │
│   - Thread A gọi read() → syscall → kernel đánh dấu A=Sleeping│
│     → A KHÔNG còn instruction nào để core chạy nữa            │
│   - Scheduler chọn Thread B (đang Ready) → core chạy B        │
│   - Nếu KHÔNG còn thread Ready nào → core chạy "idle task"     │
│     (thực thi vòng lặp HLT/no-op — core thực sự "rảnh" theo    │
│     nghĩa không làm việc có ích, nhưng vẫn đang "chạy")        │
└───────────────────────────────────────────────────────────────┘
        ▲
        │ độc lập, chạy song song với CPU
┌───────┴────────────────────────────────────────────────────┐
│ Disk / NIC (thiết bị ngoại vi, có controller + DMA riêng)      │
│   - Nhận lệnh từ syscall, tự làm việc (đọc sector, gửi packet)│
│   - Xong → gửi interrupt cho CPU                               │
└─────────────────────────────────────────────────────────────┘
```

→ **"CPU rảnh khi I/O"** = core đó **không có thread nào Ready để chạy** (run queue rỗng cho core đó), KHÔNG có nghĩa core literally "ngừng chạy" — nó chạy idle loop. Nếu **có thread khác Ready**, core lập tức chạy thread đó — đây chính là lý do tại sao "200 PT, 195 đang block I/O" thì 4 core vẫn bận rộn với 5 PT còn lại (nếu có) hoặc với thread của process khác trên máy.


*Kết:* "CPU rảnh khi I/O" = core không còn instruction nào của tiến trình đó để chạy, chuyển sang chạy thread khác (hoặc idle). Câu hỏi tự nhiên tiếp theo: **nếu chương trình chỉ có 1 luồng duy nhất, ai sẽ "thay" nó dùng core lúc đó?** → phần 2.
---

## 2. Lịch sử & vấn đề gốc rễ

*Mở:* Phần 1 chỉ ra: nếu chỉ có 1 luồng, core sẽ rảnh phí phạm khi I/O. Phần này kể lại đúng quá trình lịch sử dẫn tới giải pháp — và cái giá phải trả của giải pháp đó.

### 2.1. Vấn đề ban đầu: single-thread, CPU rảnh khi chờ I/O

```java
// Không có thread: tuần tự
while (true) {
    Socket client = serverSocket.accept();
    handleRequest(client); // gọi read() → syscall → thread Sleeping
                            // core: nếu KHÔNG có process/thread nào khác Ready
                            //       → chạy idle loop → "CPU rảnh" thật sự
                            //       (vì chương trình chỉ có 1 thread duy nhất!)
}
```

So với phần 1: ở chương trình **đa thread**, khi 1 thread block, core còn các thread khác để chạy → core không rảnh. Nhưng ở chương trình **đơn luồng** này, không có thread nào khác của process này → nếu process này là việc duy nhất quan trọng trên máy, core gần như "bỏ phí" thời gian chờ I/O đó. **Đây chính là động lực sinh ra multi-thread.**

### 2.2. Process → nặng (heap riêng, IPC phức tạp) → Thread ra đời

```
Process (JVM)
 ├── Heap (shared)        ← các thread đọc/ghi chung, trao đổi dữ liệu
 ├── Method Area (shared)
 ├── Thread 1: own Stack, own PC
 ├── Thread 2: own Stack, own PC
 └── Thread 3: own Stack, own PC
```

- **Heap share** → các thread trao đổi dữ liệu được.
- **Stack riêng** → mỗi thread có execution path độc lập (local vars, call frames không đè lên nhau).

### 2.3. Vấn đề mới sinh ra: Race Condition

```java
public class Counter {
    private int count = 0;
    public void increment() { count++; } // KHÔNG atomic
}
```

`count++` = 3 bước: LOAD → ADD → STORE. Hai thread interleave → mất 1 lần increment.

→ Đây là gốc rễ sinh ra toàn bộ concurrency toolkit: `synchronized`, `volatile`, `Lock`, `Atomic*`.

*Kết:* Thread giải quyết được bài toán "CPU rảnh" của phần 1 bằng cách cho nhiều luồng share heap — nhưng share heap lại sinh ra race condition, kéo theo cả bộ công cụ đồng bộ hóa của Java. Vậy Java hiện thực hóa "nhiều luồng" cụ thể như thế nào? → phần 3.

---

## 3. 3 tầng Thread: OS Thread — JVM Thread — Runtime

*Mở:* Thread không phải 1 khái niệm duy nhất — Java đã đi qua 3 giai đoạn để hiện thực "nhiều luồng chạy song song" hiệu quả hơn, mỗi giai đoạn là phản hồi cho nhược điểm của giai đoạn trước.

### 3.1. OS Thread (Kernel Thread / Native Thread)

- Mỗi OS thread có **TCB (Thread Control Block)** trong kernel: registers, PC, stack pointer, state.
- **Context switch** do kernel làm: ~1-10 microsecond.
- Mỗi OS thread ~**1MB stack** mặc định (Linux) → 1000 thread ≈ 1GB RAM.
- Giới hạn: vài nghìn thread / process.
- Linux: NPTL (Native POSIX Thread Library), gốc là `clone()` syscall.

### 3.2. JVM Thread (`java.lang.Thread`) — evolution

**(a) Green Threads (Java ≤1.1)** — JVM tự schedule trong user space, 1 OS thread duy nhất → không tận dụng multi-core, 1 thread block I/O thì cả JVM đứng hình.

**(b) Native Threads / Platform Thread, 1:1 mapping (Java 1.3+)** — mỗi `new Thread()` → 1 OS thread thật (`pthread_create`). OS schedule, tận dụng multi-core, nhưng kế thừa nhược điểm: tốn RAM, context switch đắt.

**(c) Virtual Thread / Project Loom (Java 21+)** — M:N mapping. M virtual thread chạy trên N carrier (OS thread), N = số core. Siêu nhẹ, tạo triệu VT vẫn ổn.

### 3.3. Multi-thread Runtime — Concurrency vs Parallelism

- **Concurrency**: nhiều task xen kẽ (có thể trên 1 core, time slicing).
- **Parallelism**: nhiều task chạy thật cùng lúc (cần nhiều core).
- 4 thread / 2 core → vừa concurrency vừa 1 phần parallelism.
- 4 thread / 1 core → chỉ concurrency (giả lập song song qua time slicing).

### Bảng tổng kết

| Tầng | Ai quản lý | Cost | Schedule by |
|---|---|---|---|
| OS Thread | Kernel | Nặng (~1MB stack) | OS scheduler |
| Java Thread (platform) | JVM wrap OS thread (1:1) | = OS Thread cost | OS scheduler |
| Virtual Thread (Loom) | JVM (M:N lên carrier) | Nhẹ (~vài KB, grow dần) | JVM scheduler |
| Runtime execution | CPU core | — | Time slicing + multi-core |

*Kết:* Platform Thread (1:1 với OS thread) là mô hình hiện hành phổ biến nhất, Virtual Thread (M:N) là bước tiến mới. Nhưng "1:1" và "M:N" thực ra map với CPU core ra sao? → phần 4.

---

## 4. PT ↔ OS Thread ↔ CPU Core — quan hệ mapping

*Mở:* Câu nói "PT không map 1-1 với core" hay bị hiểu lầm — phần này tách rõ 2 quan hệ mapping khác nhau để làm nền cho toàn bộ phần lý luận về scheduler phía sau.

```
PT (java.lang.Thread)  ←──1:1, CỐ ĐỊNH──→  OS Thread  ←──N:M, ĐỘNG──→  CPU Core
   (logical-Java)                          (logical-kernel)            (PHYSICAL)
```

- **PT ↔ OS Thread: LUÔN 1:1**, cố định suốt đời thread (đây là lý do PT gọi là "native thread" / "1:1 threading model").
- **OS Thread ↔ Core: N:M, ĐỘNG** — do OS scheduler quyết định mỗi time-slice, KHÔNG cố định.
- → "**PT không map 1-1 với core**" = nói về quan hệ tầng 2 (OS Thread ↔ Core), KHÔNG phải PT ↔ OS Thread.

**Tại sao 200 PT vẫn chạy được trên 4 core?**
- Nếu đa số PT đang `BLOCKED` (chờ I/O) → chỉ vài PT `Ready` thực sự tranh CPU → 4 core đủ dùng.
- Vấn đề chỉ xảy ra khi nhiều PT cùng `RUNNABLE` (CPU-bound) → context switch overhead thật.

*Kết:* PT↔OS Thread là 1:1 cố định; OS Thread↔Core là N:M động. Cái "động" đó do ai quyết định, và dựa vào tiêu chí nào? → phần 5, đi vào cơ chế scheduler thật.

---

## 5. Run queue / Ready queue & Time-slice

*Mở:* Để hiểu "OS Thread ↔ Core là N:M động" ở phần 4, cần biết scheduler dùng cấu trúc dữ liệu và quy tắc gì để quyết định ai được chạy, trong bao lâu.

### 5.1. Run queue = Ready queue (2 tên, 1 khái niệm)

- "Ready queue" → thuật ngữ lý thuyết OS (gắn với state "Ready" trong process state diagram).
- "Run queue" → thuật ngữ Linux kernel thực tế (`struct rq`).
- Là hàng đợi (mỗi core 1 cái, Linux CFS dùng red-black tree) chứa các thread `Ready` — chỉ thiếu core để chạy.
- Thread `Sleeping` (Blocked/Waiting) → **KHÔNG nằm trong run queue nào** → vô hình với scheduler, không tốn CPU cycle.

### 5.2. Time-slice (quantum)

- Khoảng thời gian tối đa 1 thread được chạy liên tục trên core trước khi kernel buộc dừng (timer interrupt).
- Hết time-slice → `Running → Ready`, đẩy lại vào run queue, scheduler chọn thread khác.
- Đảm bảo **fairness** — không thread nào chiếm core vĩnh viễn.

### 5.3. Process state diagram ↔ Linux ↔ Java mapping

| State diagram | Linux thực tế | `Thread.getState()` (PT) |
|---|---|---|
| New | task chưa `fork()`/`clone()` xong | `NEW` |
| **Ready** (trong run/ready queue) | `TASK_RUNNING` (chờ lượt) | `RUNNABLE` |
| Running | `TASK_RUNNING` (đang trên core) | `RUNNABLE` |
| Waiting/Blocked | `TASK_INTERRUPTIBLE`/`TASK_UNINTERRUPTIBLE` | `BLOCKED`/`WAITING`/`TIMED_WAITING`, hoặc `RUNNABLE` (nếu I/O syscall) |
| Terminated | `TASK_DEAD` | `TERMINATED` |

**Lưu ý:** Linux gộp Ready + Running thành `TASK_RUNNING`, khác nhau ở cờ `on_cpu`.

*Kết:* Run queue (= ready queue) chứa các thread `Ready`; time-slice đảm bảo không ai chiếm core vĩnh viễn. Áp 2 khái niệm này vào `Thread.State` của Java sẽ ra sao? → phần 6.

---

## 6. `Thread.State` đầy đủ & điều kiện được OS scheduler chọn

*Mở:* Phần 5 đã có run queue + time-slice ở tầng OS. Phần này map các khái niệm đó vào `Thread.getState()` mà developer Java thấy được — và chỉ ra điểm dễ hiểu sai nhất.

```java
public enum State {
    NEW, RUNNABLE, BLOCKED, WAITING, TIMED_WAITING, TERMINATED
}
```

| PT State | OS Thread state | Scheduler làm gì |
|---|---|---|
| `NEW` | chưa tồn tại | — |
| `RUNNABLE` (CPU work) | Ready/Running | Time-slice lên core — **ĐƯỢC chọn** |
| `RUNNABLE` (đang native I/O syscall) | Sleeping | Loại khỏi run queue — **KHÔNG được chọn** (RUNNABLE "giả") |
| `BLOCKED` (chờ monitor) | Sleeping (monitor wait queue) | Loại khỏi run queue, chờ `monitorexit` notify → Ready |
| `WAITING`/`TIMED_WAITING` | Sleeping | Loại khỏi run queue, chờ notify/timeout → Ready |
| `TERMINATED` | destroyed | — |

### Key insight — RUNNABLE là điều kiện CẦN nhưng KHÔNG ĐỦ

```
PT = RUNNABLE
  ├── case A: đang chạy CPU logic   → OS thread = Ready/Running → ĐƯỢC chọn
  └── case B: đang trong native I/O → OS thread = Sleeping      → KHÔNG được chọn
```

`Thread.getState()` KHÔNG phân biệt được 2 case này — phải xem OS-level state (`/proc/<pid>/task/<tid>/stat`) mới biết chính xác.

**Cơ chế chuyển Sleeping (quan trọng — không phải scheduler "thông minh phân loại"):**

```
PT gọi socket.read() → SYSCALL
  → kernel thấy data CHƯA SẴN SÀNG
  → kernel TỰ ĐỘNG chuyển: Running → Sleeping (TASK_INTERRUPTIBLE)
  → gắn vào wait queue của device driver, loại khỏi run queue
  ... interrupt khi data sẵn sàng ...
  → Sleeping → Ready → vào lại run queue
```

→ Đây là cơ chế **cơ học do syscall gây ra**, không phải scheduler "soi" và quyết định.

**Tóm tắt chốt:**
- `BLOCKED`/`WAITING`/`TIMED_WAITING` → **chắc chắn KHÔNG** được chọn.
- `RUNNABLE` → **có thể** được chọn (CPU work) hoặc **không** (I/O-sleep, JVM không track được).

*Kết:* `RUNNABLE` là điều kiện cần nhưng không đủ — có thể đang thực sự chạy, hoặc đang "giả vờ runnable" vì đang sleep ở syscall I/O. Giờ đặt PT và VT cạnh nhau trong chính case I/O này, sự khác biệt sẽ hiện rõ → phần 7.

---

## 7. PT vs VT khi gặp I/O bound — bảng trạng thái 4 tầng

*Mở:* Có đủ nền tảng (run queue, time-slice, state) để so sánh trực diện: cùng gặp I/O hoặc CPU-bound, PT và VT phản ứng khác nhau ra sao ở cả 4 tầng Core–OS Thread–PT/VT.

### 7.1. Case I/O-bound (KHÔNG synchronized)

| Tầng | PT | VT |
|---|---|---|
| CPU Core | Rảnh | Rảnh |
| OS Thread | `Sleeping` (TASK_INTERRUPTIBLE), giữ slot | (carrier) **trả về pool ngay** |
| PT/VT state | `RUNNABLE` (JVM "không biết" đang sleep) | `RUNNABLE`, **unmounted**, chờ carrier |
| Resume khi | I/O complete → OS thread Sleeping→Ready → chờ lượt scheduler | I/O complete → VT vào queue Ready → JVM mount lên **carrier nào đó đang rảnh** (có thể KHÁC carrier ban đầu) |

**Khác biệt cốt lõi:** PT giữ "chỗ" (OS thread) trong lúc sleep — tốn RAM nhưng không tốn CPU. VT **trả chỗ** (carrier) ngay — carrier dùng cho VT khác trong lúc chờ.

### 7.2. Case CPU-bound (không I/O, không lock)

| Tầng | PT | VT |
|---|---|---|
| State | `RUNNABLE` | `RUNNABLE`, **mounted**, KHÔNG unmount (không có blocking call) |
| Hệ quả | N PT > M core → time-slice, mỗi PT chạy 1 lát rồi nhường | Carrier bị "chiếm" suốt — nếu nhiều VT CPU-bound → carrier pool cạn, VT khác chờ **carrier**, không chờ core |

*Kết:* Ở I/O thường, VT "trả carrier" ngay — đây là lợi thế cốt lõi. Nhưng có 1 trường hợp VT KHÔNG trả được carrier, dù I/O hoàn toàn bình thường → phần 8, pitfall lớn nhất của VT.

---

## 8. `synchronized` — Pinning (vấn đề kinh điển nhất)

*Mở:* Phần 7 để lại 1 câu hỏi mở: trường hợp nào VT không unmount được? Câu trả lời là `synchronized` — cơ chế lock cũ của Java, được thiết kế từ thời chưa có khái niệm carrier. Trước khi đi vào pinning, cần chốt lại 1 chiều của quan hệ mount/unmount: **ai mount/unmount ai**.

### 8.0. Chốt thuật ngữ: VT mount/unmount khỏi Carrier — không phải ngược lại

```
VT  ──mount──>  Carrier (= 1 PT/OS thread)
```

VT là cái **được mount lên** carrier (giống "người" ngồi vào "ghế"). Khi gặp I/O block:

```
VT unmount khỏi Carrier
  → VT: lưu continuation (state) vào heap, rời khỏi carrier
  → Carrier: được giải phóng, JVM mount 1 VT khác (đang Ready) lên carrier đó
```

**Carrier (PT/OS thread) không "tự unmount" đi đâu cả** — carrier vẫn đứng yên (vẫn là 1 OS thread cố định), chỉ là **đổi VT đang gắn lên nó**: VT cũ rời đi (unmount), VT mới được gắn vào (mount).

```
Trước:  Carrier-1 ── mounted ──> VT-1 (đang chạy)
        ↓ VT-1 gọi I/O block
Sau:    Carrier-1 ── mounted ──> VT-2 (VT-1 đã unmount, lưu vào heap)
```

→ Chủ thể thực hiện hành động "mount"/"unmount" luôn là **VT** (gắn vào hoặc rời khỏi carrier). Carrier là tài nguyên cố định (= số core), VT là cái di chuyển qua lại giữa các carrier. Phần dưới đây nói về trường hợp **VT KHÔNG unmount được** dù gặp I/O — gọi là pinning.

### 8.1. Vì sao `synchronized` pin VT?

```
synchronized (lock) { ... } → bytecode: monitorenter / monitorexit
Monitor info nằm trên C-stack (native stack) của carrier — JVM KHÔNG quản lý được,
không thể "đóng gói" để migrate continuation sang carrier khác khi unmount.
→ Java ≤23: JVM PIN VT vào carrier khi vào synchronized — cấm unmount.
```

#### Ai pin, pin cái gì, để làm gì

**JVM tự pin** (không phải OS, không phải "lock đó" tự pin). Cụ thể:

```
VT đang mount trên Carrier-1, gọi: synchronized (lock) { ... I/O block ... }
       ↓ monitorenter
```

`monitorenter` ghi nhận **"ai đang sở hữu lock này"** — record "ai sở hữu" này (Java ≤23) gắn vào **Carrier-1** ở tầng native, KHÔNG nằm trong **continuation** (phần lưu được vào heap khi unmount).

```
2 loại trạng thái của VT:

(1) Continuation: Java stack frames, local vars, PC
    → JVM lưu được vào heap, di chuyển sang carrier khác — đây là unmount/mount bình thường

(2) Monitor ownership ("Carrier-1 đang giữ lock X")
    → gắn CỨNG với Carrier-1 ở tầng native/JVM internal
    → JVM (≤23) KHÔNG tách được (2) để gắn lại cho Carrier-2
```

**Nếu JVM vẫn cố unmount khi đang giữ lock, sai ở đâu?**

```
Giả sử unmount VT khỏi Carrier-1, mount lên Carrier-2:
  - "Quyền sở hữu lock X" vẫn ghi nhận là Carrier-1
  - VT (chạy trên Carrier-2) tiếp tục code, đến lúc gọi monitorexit
  - monitorexit thực thi TRÊN Carrier-2
  - JVM kiểm tra: "Carrier-2 đang cố nhả lock X — nhưng Carrier-2
    CHƯA TỪNG được ghi nhận là owner của X" → mismatch ownership
  → có thể: exception, deadlock giả, hoặc corrupt monitor state
```

→ **Pin = JVM tự chặn trước mismatch này.** Khi VT đang giữ ≥1 monitor (đã `monitorenter`, chưa `monitorexit`), JVM đặt cờ "pinned": **mọi điểm unmount (kể cả gặp blocking I/O) bị bỏ qua** — VT cứ chạy/block tiếp NGAY TRÊN Carrier-1.

**Mục đích = correctness, không phải performance:**

```
Invariant cần giữ: "owner của 1 monitor luôn là carrier đã monitorenter nó,
                     cho tới khi chính carrier đó monitorexit"
JVM ≤23 chọn cách đơn giản nhất để giữ invariant: KHÔNG DI CHUYỂN carrier
trong lúc VT đang giữ monitor — tức là pin.
```

**Cái giá:** carrier "đóng băng" cùng VT cho tới `monitorexit` — nếu trong lúc đó VT gặp I/O block, carrier cũng sleeping theo và KHÔNG được trả về pool. Carrier pool nhỏ (=core) → 1-2 VT pin có thể cạn cả pool.

**Java 24 (JEP 491)** giải quyết tận gốc: monitor ownership cũng lưu/khôi phục được qua heap giống continuation (gắn với VT, không gắn cứng carrier) → unmount vẫn giữ đúng invariant → pin biến mất với `synchronized`.

### 8.2. Case synchronized + I/O (Java ≤23)

**(a) PT vào synchronized, gặp I/O bên trong:**
- Giống case I/O thường: OS thread `Sleeping`, core rảnh, monitor vẫn do PT này giữ.

**(b) PT khác chờ acquire lock đó:**
- State = `BLOCKED`, OS thread `Sleeping` trong monitor wait queue, resume khi `monitorexit` → wake up.

**(c) VT vào synchronized, gặp I/O bên trong → PIN:**
- Carrier (OS thread) `Sleeping` ở syscall (core rảnh) NHƯNG **carrier KHÔNG được trả về pool** — VT pinned, kẹt cùng carrier.

**(d) VT khác chờ lock đó (Java ≤23):**
- Carrier cũng bị giữ tương tự, mất khỏi pool cho tới khi acquire được lock.

### 8.3. Tại sao "blast radius" của VT lớn hơn PT

```
PT pool 200 = 200 "làn" độc lập → lock kẹt vài làn, còn ~190 làn khác chạy việc khác.

Carrier pool 4 (=4 core) = 4 "làn" CHUNG cho TOÀN BỘ VT trong JVM
→ lock kẹt 4 làn (do pin + chờ lock) → KẸT TOÀN BỘ hệ thống,
  dù các endpoint khác không liên quan đến lock đó.
```

| | Platform Thread | Virtual Thread (pin, Java ≤23) |
|---|---|---|
| Đơn vị bị mất | 1 OS thread | 1 carrier |
| Pool size | ~200 | = số core (4-8) |
| Tỷ lệ mất/tổng (10 req/s dính lock, 500ms/req) | ~5/200 = 2.5% | có thể 4/4 = 100% |
| Request không liên quan có ảnh hưởng? | Không | **Có — toàn app treo** |

### 8.4. Java 24 (JEP 491) — fix

- JVM có thể unmount VT khi đang trong `synchronized` (monitor lưu vào heap, không pin nữa).
- Pinning vẫn xảy ra với: JNI call, native code, library cũ chưa update.

### 8.5. Phát hiện & fix

```bash
-Djdk.tracePinnedThreads=full   # log full stack trace khi VT bị pin
```

```java
// ❌ Anti-pattern
synchronized (lock) {
    User u = userClient.getUser(id);  // I/O trong lock
    cache.put(id, u);
}

// ✅ Fix 1: ReentrantLock (không bao giờ pin — implement bằng AQS + LockSupport.park/unpark)
private final ReentrantLock lock = new ReentrantLock();
public String good() {
    lock.lock();
    try { return apiClient.callSlowApi(); }
    finally { lock.unlock(); }
}

// ✅ Fix 2: tách I/O ra khỏi critical section
User u = userClient.getUser(id);   // không cần lock
synchronized (lock) { cache.put(id, u); }  // chỉ lock đoạn cần thiết (nano giây)

// ✅ Fix 3: concurrent data structure / cache library
LoadingCache<Long, User> cache = Caffeine.newBuilder()
    .maximumSize(10_000)
    .expireAfterWrite(Duration.ofMinutes(5))
    .build(userClient::getUser);
```

### Bảng giải pháp lock cho VT

| Cách | Pin VT? | Mutex? |
|---|---|---|
| `synchronized` (Java ≤23) | ✅ pin nếu có I/O trong block | ✅ |
| `synchronized` (Java 24+) | ❌ | ✅ |
| `ReentrantLock` | ❌ | ✅ |
| `ReentrantReadWriteLock` | ❌ | ✅ (read concurrent) |
| `Semaphore` | ❌ | ✅ N concurrent |
| `ConcurrentHashMap` | ❌ | per-bucket lock |
| `AtomicXxx` (CAS) | ❌ | lock-free |

**Cảnh báo khác:** `String.intern()`, `println()` (PrintStream có `synchronized`), `Hashtable`, `Vector`, `StringBuffer` — tránh trong hot path khi dùng VT. Fix logging bằng `AsyncAppender` (Logback).

*Kết:* `ReentrantLock` và các cấu trúc concurrent khác không pin vì không dựa vào C-stack của carrier. Nhưng pinning chỉ là 1 lý do carrier hiếm — vậy tại sao carrier pool lại nhỏ đến mức 1 lock có thể làm cạn cả pool? → phần 9.

---

## 9. Tại sao Carrier pool = số core (theo thiết kế)

*Mở:* Phần 8 cho thấy carrier pool nhỏ (=core) là lý do pinning gây hậu quả lớn. Phần này giải thích tại sao con số đó là **thiết kế có chủ đích**, không phải giới hạn tạm thời có thể tăng tùy ý.

```
Carrier = "chỗ ngồi" để VT chạy CPU work thực sự.
Carrier > core → carrier (vốn là PT) phải time-slice trên core
              → quay lại đúng vấn đề PT gặp (context switch, cache thrashing)
              → KHÔNG giải quyết gì thêm.
```

- Override được: `-Djdk.virtualThreadScheduler.parallelism=N` — nhưng là band-aid, không phải fix gốc.
- VT giải quyết bài toán "nghìn thread chờ I/O" bằng unmount — KHÔNG cần carrier cho VT đang chờ. Carrier chỉ cần đủ cho CPU work **đang chạy đồng thời** = max = số core.

*Kết:* Carrier = chỗ để chạy CPU work thật, nên carrier > core là vô nghĩa — quay lại đúng vấn đề của PT. Vậy nếu carrier vẫn bị giới hạn chặt như PT, cái gì làm VT "rẻ" hơn PT đến mức tạo được hàng triệu? → phần 10.

---

## 10. Tại sao tạo VT rẻ hơn PT

*Mở:* Carrier thì giới hạn = core (phần 9), nhưng VT lại tạo được hàng triệu — vậy "cái rẻ" nằm ở đâu, không phải ở carrier mà ở chính bản thân VT.

| | PT | VT |
|---|---|---|
| Nơi tạo | Kernel space (`pthread_create` syscall) | User space (JVM heap, object thường) |
| Stack | Fixed ~1MB, reserved trước | Dynamic, bắt đầu vài trăm byte–vài KB, grow khi cần |
| Context switch | Kernel-level, save/restore full register set | User-level, copy continuation (con trỏ + frame data) trong heap |
| Giới hạn | Vài nghìn | Hàng triệu |

*Kết:* VT rẻ vì sống trong heap, không đụng kernel khi tạo/switch. Sự rẻ đó đến từ việc JVM tự quản lý mount/unmount — nghĩa là có thêm 1 lớp "điều phối" mà PT không có. Lớp đó hoạt động thế nào? → phần 11.

---

## 11. 2 lớp Scheduler

*Mở:* Toàn bộ hành vi mount/unmount/pinning đã nói đều do 1 thành phần điều phối — phần này gọi tên và đặt nó trong bức tranh tổng với OS scheduler.

```
JVM Scheduler (ForkJoinPool-based)
  → quyết định: VT nào mount lên carrier nào, khi nào unmount
       ↓ (carrier = 1 PT)
OS Scheduler (kernel)
  → quyết định: carrier (PT) nào chạy trên core nào, khi nào
       ↓
CPU Core
```

| | Scheduler | Đơn vị | Schedule lên |
|---|---|---|---|
| PT | OS Scheduler | OS Thread | CPU core |
| VT | JVM Scheduler | Virtual Thread | Carrier (=PT, OS schedule lên core) |

VT chịu **2 lớp** scheduling, PT chỉ chịu **1 lớp**. JVM "đứng giữa" → có thể can thiệp unmount/mount khi I/O — điều OS không làm được với PT vì OS không biết logic nghiệp vụ bên trong thread.

*Kết:* VT chịu 2 lớp scheduling (JVM → carrier → OS → core), PT chỉ 1 lớp. Mô hình "thêm 1 lớp điều phối user-space để scale I/O" này có quen không? → phần 12, đặt cạnh Go Goroutine.

---

## 12. VT vs Go Goroutine

*Mở:* VT không phải ý tưởng cô lập của Java — đặt cạnh mô hình goroutine của Go để thấy VT kế thừa ý tưởng nào, khác ở đâu.

| | Virtual Thread | Go Goroutine |
|---|---|---|
| Model | **M:N** (carrier = số core) | **M:N** (GOMAXPROCS) |
| Code style | Blocking-style bình thường | Blocking-style bình thường |
| Khi gặp I/O | Unmount, code đứng yên tại chỗ gọi, JVM tự resume | Tự "park" goroutine, free OS thread |
| CPU-bound | Chỉ chiếm 1 carrier | Chỉ chiếm 1 OS thread |
| Multi-core thật | Có sẵn (carrier=core) | Có sẵn |

```java
// Java + VT — code tuần tự, JVM tự lo unmount/mount
@GetMapping("/order/{id}")
public OrderDetailDTO get(@PathVariable Long id) {
    Order order = orderRepo.findById(id);          // unmount tự động
    User user = userClient.getUser(order.getUserId());
    Payment pay = paymentClient.getPayment(order.getPayId());
    return assemble(order, user, pay);
}
```

```go
// Go — code tuần tự, runtime tự lo park/resume goroutine
func getOrder(id int64) OrderDetail {
    order := orderRepo.FindById(id)
    user := userClient.GetUser(order.UserId)
    pay := paymentClient.GetPayment(order.PayId)
    return assemble(order, user, pay)
}
```

**Tóm:** VT gần như cùng mô hình với goroutine — M:N, code tuần tự, runtime tự pause/resume, có parallelism đa core thật. Khác biệt chủ yếu nằm ở chi tiết implementation (continuation trong JVM heap vs goroutine stack do Go runtime quản lý) và cách lộ ra cho developer (VT vẫn là `Thread`, có thể dùng mọi API `java.util.concurrent` cũ).

*Kết:* VT và goroutine cùng là M:N model — code tuần tự, runtime tự pause/resume khi I/O. Lý thuyết đã đủ — phần còn lại áp toàn bộ vào 1 framework thực tế: Spring Boot.

---

## 13. Thực chiến Spring Boot

*Mở:* Mọi khái niệm từ phần 1-12 (carrier, pinning, I/O-bound vs CPU-bound, throughput vs latency) giờ được áp vào các thành phần cụ thể của 1 ứng dụng Spring Boot: Tomcat pool, `@Async`, `CompletableFuture`, và Virtual Thread config.

### 13.1. Tomcat thread pool mặc định

```yaml
server:
  tomcat:
    threads:
      max: 200
      min-spare: 10
    accept-count: 100
```

```
Client → Tomcat Connector (NIO) → lấy 1 worker thread (http-nio-8080-exec-N)
       → DispatcherServlet → Controller → Service → Repo → trả thread về pool
```

### 13.2. Vấn đề: blocking I/O cạn pool

```java
@GetMapping("/order/{id}")
public OrderDetailDTO getOrderDetail(@PathVariable Long id) {
    Order order = orderRepo.findById(id);              // 50ms
    User user = userServiceClient.getUser(...);         // 200ms
    Payment pay = paymentServiceClient.getPayment(...); // 300ms
    Shipping ship = shippingClient.getShipping(...);    // 250ms
    return assemble(order, user, pay, ship);            // tổng ~800ms, chiếm 1 thread 800ms
}
```

250 req/s → pool 200 cạn → request 201 xếp hàng → tăng latency/timeout.

### 13.3. `@Async` — background task

```java
@Configuration
@EnableAsync
public class AsyncConfig {
    @Bean(name = "emailExecutor")
    public ThreadPoolTaskExecutor emailExecutor() {
        ThreadPoolTaskExecutor ex = new ThreadPoolTaskExecutor();
        ex.setCorePoolSize(5);
        ex.setMaxPoolSize(20);
        ex.setQueueCapacity(500);
        ex.setThreadNamePrefix("email-");
        ex.setRejectedExecutionHandler(new ThreadPoolExecutor.CallerRunsPolicy());
        ex.setWaitForTasksToCompleteOnShutdown(true);
        ex.setAwaitTerminationSeconds(30);
        ex.initialize();
        return ex;
    }
}

@Service
public class NotificationService {
    @Async("emailExecutor")
    public void sendEmail(String to, String content) {
        emailClient.send(to, content); // caller return ngay, không đợi
    }
}
```

**Pitfalls:**
- Default executor = `SimpleAsyncTaskExecutor` → tạo thread mới mỗi lần, không giới hạn → OOM. Luôn custom executor.
- **Self-invocation không async**: `this.method()` bypass AOP proxy.
  ```java
  // ❌ this.sendNotification() KHÔNG async
  // ✅ tách sang bean khác, inject và gọi qua proxy
  ```
- Return value: dùng `CompletableFuture<T>`, caller `.get()`.

**RejectedExecutionHandler:**

| Handler | Hành vi |
|---|---|
| `AbortPolicy` (default) | Throw exception |
| `CallerRunsPolicy` | Caller tự chạy → backpressure tự nhiên (thường dùng nhất) |
| `DiscardPolicy` | Im lặng bỏ |
| `DiscardOldestPolicy` | Bỏ task cũ nhất, thêm task mới |

### 13.4. `CompletableFuture` — parallel I/O trong 1 request

```java
@Service
@RequiredArgsConstructor
public class OrderDetailService {
    private final Executor ioExecutor; // luôn truyền executor riêng

    public OrderDetailDTO getOrderDetail(Long id) {
        Order order = orderRepo.findById(id).orElseThrow(); // 50ms

        CompletableFuture<User> userFuture = CompletableFuture.supplyAsync(
            () -> userClient.getUser(order.getUserId()), ioExecutor);
        CompletableFuture<Payment> payFuture = CompletableFuture.supplyAsync(
            () -> paymentClient.getPayment(order.getPayId()), ioExecutor);
        CompletableFuture<Shipping> shipFuture = CompletableFuture.supplyAsync(
            () -> shippingClient.getShipping(order.getShipId()), ioExecutor);

        CompletableFuture.allOf(userFuture, payFuture, shipFuture).join();

        return new OrderDetailDTO(order, userFuture.join(), payFuture.join(), shipFuture.join());
        // tổng: 50ms + max(200,300,250) = ~350ms (thay vì 800ms tuần tự)
    }
}
```

**Lưu ý:** KHÔNG dùng `supplyAsync(...)` không truyền executor → mặc định `ForkJoinPool.commonPool()` (size = core-1), share với cả JVM (parallel stream, GC...).

**Chaining nâng cao:**
```java
userFuture.thenCompose(user -> CompletableFuture.supplyAsync(() -> addressClient.get(user.getAddressId()), ioExecutor));
userFuture.thenCombine(payFuture, (user, pay) -> new UserPaymentDTO(user, pay));
userFuture.exceptionally(ex -> User.GUEST);
userFuture.handle((user, ex) -> ex != null ? User.GUEST : user);
userFuture.orTimeout(500, TimeUnit.MILLISECONDS);
userFuture.completeOnTimeout(User.GUEST, 500, TimeUnit.MILLISECONDS);
```

### 13.5. Concurrent vs Parallel trong Spring

| | Concurrent | Parallel |
|---|---|---|
| Khái niệm | Nhiều task xen kẽ trên CPU | Nhiều task chạy thật cùng lúc |
| Phù hợp | I/O-bound (DB, HTTP) | CPU-bound (tính toán) |
| Spring tool | `CompletableFuture` + `ioExecutor` (thread > core) | `parallelStream` + `ForkJoinPool` (thread = core) |

```java
List<Long> hashes = numbers.parallelStream() // CPU-bound thật
    .map(this::expensiveHash)
    .toList();
```

**Rule of thumb pool size:**
```
I/O-bound  ≈ số core × (1 + wait_time/cpu_time)   → thường 20-200
CPU-bound  ≈ số core (hoặc +1)                     → thường 4-16
```

```java
@Bean("ioExecutor")
public ThreadPoolTaskExecutor ioExecutor() {
    ThreadPoolTaskExecutor ex = new ThreadPoolTaskExecutor();
    ex.setCorePoolSize(20); ex.setMaxPoolSize(100); ex.setQueueCapacity(1000);
    ex.setThreadNamePrefix("io-");
    ex.setRejectedExecutionHandler(new ThreadPoolExecutor.CallerRunsPolicy());
    ex.initialize();
    return ex;
}

@Bean("cpuExecutor")
public ThreadPoolTaskExecutor cpuExecutor() {
    int cores = Runtime.getRuntime().availableProcessors();
    ThreadPoolTaskExecutor ex = new ThreadPoolTaskExecutor();
    ex.setCorePoolSize(cores); ex.setMaxPoolSize(cores); ex.setQueueCapacity(500);
    ex.setThreadNamePrefix("cpu-");
    ex.initialize();
    return ex;
}
```

### 13.6. Virtual Threads trong Spring Boot 3.2+

```yaml
spring:
  threads:
    virtual:
      enabled: true
```

```java
// Code tuần tự bình thường — KHÔNG cần CompletableFuture cho throughput
// (nhưng vẫn CẦN CompletableFuture nếu muốn giảm LATENCY của 1 request)
@GetMapping("/order/{id}")
public OrderDetailDTO getOrderDetail(@PathVariable Long id) {
    Order order = orderRepo.findById(id);
    User user = userClient.getUser(...);
    Payment pay = paymentClient.getPayment(...);
    Shipping ship = shippingClient.getShipping(...);
    return assemble(...);
}
```

**Quan trọng — VT KHÔNG giảm latency, chỉ tăng throughput:**

| Setup | Latency 1 req | Throughput |
|---|---|---|
| Platform thread + sequential | 800ms | ~200 req đồng thời |
| Platform thread + `CompletableFuture.allOf` | ~350ms | ~200 req đồng thời |
| Virtual thread + sequential | 800ms | ~10000+ req đồng thời |
| Virtual thread + `CompletableFuture.allOf` | ~350ms | ~10000+ req đồng thời |

→ Muốn cả 2 (latency thấp + throughput cao): vẫn cần `CompletableFuture` + bật VT.

**Khi nào KHÔNG nên dùng VT:**
```java
@Async
public void cpuHeavyTask() {
    bigMatrixMultiplication(); // CPU-bound — VT vô nghĩa, dùng platform pool
}
```

### Cheat sheet quyết định

```
HTTP request handler (mặc định)        → Tomcat worker pool, không cần làm gì
Background task (mail, audit)          → @Async + custom TaskExecutor
Gọi N service song song trong 1 request → CompletableFuture.supplyAsync + ioExecutor
Batch CPU-heavy (image, ML, encrypt)   → parallelStream / cpuExecutor (size=core)
Scheduled task                          → @Scheduled + custom TaskScheduler
App >1000 concurrent, chủ yếu I/O      → Virtual Threads
```

*Kết:* Bật VT trong Spring Boot rất đơn giản (1 dòng config), nhưng hiệu quả thật chỉ đến nếu hiểu đúng throughput vs latency (phần 7, 12) và đã loại bỏ pinning (phần 8). Trước khi tổng kết, cần nhìn lại: 1 request HTTP block I/O thực ra ảnh hưởng đến **pool nào** trong số rất nhiều pool tồn tại song song? → phần 14.

---

## 14. Các PT pool khi deploy Spring Boot — pool nào ảnh hưởng bởi blocking I/O ở Controller?

*Mở:* Phần 13 dùng nhiều loại pool (Tomcat, `@Async`, HikariCP, Kafka...) — phần này liệt kê đầy đủ và xác định chính xác pool nào bị ảnh hưởng khi 1 request block I/O ở Controller.

| Pool | Default size | Cấu hình |
|---|---|---|
| **Tomcat worker pool** | 200 | `server.tomcat.threads.max` |
| `@Async` executor | tùy config | `ThreadPoolTaskExecutor` bean |
| `@Scheduled` task pool | 1 (default!) | `spring.task.scheduling.pool.size` |
| `ForkJoinPool.commonPool()` | số core - 1 | `-Djava.util.concurrent.ForkJoinPool.common.parallelism` |
| HikariCP connection pool | 10 | `spring.datasource.hikari.maximum-pool-size` |
| Kafka consumer threads | = `concurrency` | `spring.kafka.listener.concurrency` |
| Reactor Netty event loop (WebFlux) | số core | — |

→ 1 request HTTP block I/O → ảnh hưởng **Tomcat worker pool**. Các pool khác độc lập, không bị ảnh hưởng trực tiếp (trừ khi tự chúng cũng cạn vì lý do riêng).

*Kết:* Chỉ Tomcat worker pool bị ảnh hưởng trực tiếp — các pool khác độc lập. Đến đây, toàn bộ kiến thức từ phần 1 đến 14 đã đủ để chốt lại thành 1 bảng so sánh PT vs VT duy nhất → phần 15.

---

## 15. Bảng tổng hợp PT vs VT — Key points

*Mở:* Đây là bảng "rút gọn" toàn bộ phần 1-14 — nếu chỉ nhớ 1 phần của tài liệu, nên là phần này.

### Elevator pitch (30s)

> "PT là 1:1 với OS thread — mỗi PT chiếm 1 OS thread thật (~1MB stack), do OS scheduler quản lý. VT là M:N — nhiều VT chạy trên ít carrier thread (= số core), do JVM scheduler quản lý. Khi VT gặp blocking I/O, JVM unmount nó khỏi carrier để carrier phục vụ VT khác, nên có thể tạo hàng triệu VT mà không tốn tài nguyên. PT thì khi block I/O, OS thread đó đứng im, chiếm slot. VT giúp viết code blocking-style bình thường nhưng vẫn scale như non-blocking/reactive."

### Bảng so sánh

| Tiêu chí | PT | VT |
|---|---|---|
| Mapping | 1:1 với OS thread | M:N — nhiều VT : carrier (= số core) |
| Scheduler | OS scheduler | JVM scheduler (2 lớp: JVM→carrier, OS→core) |
| Cost tạo | ~1MB stack → giới hạn vài nghìn | ~vài KB → hàng triệu |
| Khi block I/O | OS thread đứng im, giữ slot | Unmount khỏi carrier → carrier free ngay, mount lại lên carrier rảnh bất kỳ khi xong |
| Code style | Blocking bình thường | Blocking bình thường (không cần reactive syntax) |
| CPU-bound | OK, time-slice | Không lợi — carrier bị giữ suốt, nên dùng = số core |
| Pitfall lớn nhất | RAM/throughput cap | **Pinning**: `synchronized` + I/O → carrier không unmount được (Java ≤23) |

### 3 insight nên chủ động nói

1. **VT không tăng performance từng request, chỉ tăng throughput** — latency 1 request vẫn vậy, nhưng số request đồng thời server chịu được tăng vượt bậc (200 → hàng chục nghìn).

2. **Pinning là pitfall lớn nhất** — `synchronized` + I/O (Java ≤23) pin VT vào carrier, carrier pool nhỏ (=core) nên dễ cạn, ảnh hưởng TOÀN JVM. Java 24 (JEP 491) fix cho `synchronized`, nhưng best practice vẫn dùng `ReentrantLock`.

3. **VT thắng I/O-bound, không lợi CPU-bound** — wait_time >> cpu_time thì VT thắng rõ; CPU-bound thì carrier=core là giới hạn cứng, VT không hơn PT.

### Migration checklist

```yaml
spring:
  threads:
    virtual:
      enabled: true   # Spring Boot 3.2+, Java 21+
```

1. Audit `synchronized` quanh I/O → thay `ReentrantLock`.
2. Check `ThreadLocal` usage (số lượng VT lớn → memory risk).
3. Tune connection pool downstream (HikariCP, HTTP client) — bottleneck mới khi throughput tăng.
4. Bật `-Djdk.tracePinnedThreads=full` ở staging trước khi prod.

**Câu chốt:** Với app I/O-bound (CRUD/microservice gọi nhiều downstream), nên dùng VT nếu code sạch. Với CPU-bound hoặc nhiều library cũ có `synchronized` nội bộ, cần benchmark kỹ — có thể performance KÉM HƠN PT.

*Kết:* Bảng so sánh, 3 insight, và checklist migration đã đủ để áp dụng vào thực tế. Phần cuối cùng nối lại toàn bộ 15 phần thành 1 mạch nhân-quả duy nhất.

---

## 16. Kết — nối lại toàn bộ mạch chuyện

Quay lại câu hỏi mở đầu ở **phần 1**: *"vì sao CPU lại rảnh khi gặp I/O?"* — câu trả lời đó là nền cho mọi thứ phía sau:

```
Phần 1: I/O block → core mất instruction để chạy → cần thread khác cho core đó làm
   ↓
Phần 2: 1 thread không đủ → nhiều thread (share heap) → race condition xuất hiện
   ↓
Phần 3-4: Java map mỗi PT = 1 OS thread (1:1, cố định)
          OS thread ↔ core là N:M, động — đây là lý do 200 PT chạy tốt trên 4 core,
          MIỄN LÀ phần lớn PT đang Sleeping (Blocked/I/O), đúng như phần 1 mô tả
   ↓
Phần 5-6: cơ chế cụ thể của "Sleeping" — run queue, time-slice,
          và vì sao Thread.getState()==RUNNABLE không đảm bảo thread đang chạy
   ↓
Phần 7: VT ra đời để tận dụng triệt để insight ở phần 1 —
        khi I/O block, đừng giữ carrier (PT) lại, TRẢ NGAY cho VT khác
        → carrier pool chỉ cần = số core (phần 9), vì carrier chỉ tồn tại
          để làm CPU work (đúng bản chất "core" ở phần 1)
   ↓
Phần 8: nhưng synchronized (cơ chế cũ, dựa vào C-stack của carrier)
        không tương thích với việc "trả carrier" này → PIN
        → đây là cái giá phải trả khi áp mô hình mới lên cơ chế lock cũ
   ↓
Phần 10-11: 2 lớp scheduler (JVM + OS) là hệ quả trực tiếp của việc
            thêm 1 tầng gián tiếp (VT → carrier) lên trên mô hình PT 1:1 cũ
   ↓
Phần 12: đặt cạnh Go Goroutine để thấy VT không phải ý tưởng mới —
         là M:N model áp dụng cho Java, theo đúng logic phần 1 (đừng lãng phí core)
   ↓
Phần 13-14: áp dụng vào Spring Boot — mọi pool (Tomcat, @Async, HikariCP...)
            đều là các con số cụ thể hóa "bao nhiêu PT/VT là đủ"
            dựa trên đúng phân tích I/O-bound vs CPU-bound ở phần 1, 7, 9
   ↓
Phần 15: chốt lại — VT thắng ở throughput (vì giải đúng vấn đề phần 1:
         carrier không bị "giữ vô ích" khi I/O), không thắng ở latency
         (vì latency là tổng thời gian I/O thật, không đổi dù dùng PT hay VT)
```

**1 câu duy nhất tóm cả tài liệu:**

> Mọi mô hình threading (PT, VT, goroutine) đều xoay quanh 1 câu hỏi: **khi 1 đơn vị thực thi đang chờ I/O (không cần CPU), tài nguyên CPU mà nó đang "giữ" có được giải phóng cho việc khác không, và với chi phí gì?** PT: không giải phóng OS thread, nhưng core thì vẫn rảnh cho OS thread khác. VT: giải phóng carrier ngay (rẻ hơn, scale hơn) — trừ khi bị pin bởi `synchronized`, lúc đó carrier bị **giữ cứng** suốt thời gian I/O dù core đang rảnh, và vì carrier pool nhỏ hơn PT pool hàng chục lần, "thiệt hại" này ảnh hưởng tới **toàn bộ JVM** chứ không chỉ riêng VT đó.

---

## Phụ lục — Thuật ngữ & viết tắt

| Thuật ngữ / viết tắt | Giải thích | Xuất hiện ở phần |
|---|---|---|
| **PT** | Platform Thread — `java.lang.Thread` truyền thống, map 1:1 với OS thread | 3, 4, 7-15 |
| **VT** | Virtual Thread (Project Loom, Java 21+) — M:N với carrier | 3, 7-15 |
| **Carrier (carrier thread)** | OS thread (PT) mà 1 VT "mượn" để thực thi CPU work | 3, 7-11 |
| **Mount / Unmount** | Gắn/tháo 1 VT vào/khỏi 1 carrier | 7, 8 |
| **Pinning (pin)** | VT không unmount được khỏi carrier (do `synchronized`, JNI...) | 8 |
| **Continuation** | Cấu trúc lưu trạng thái (stack frames, PC) của 1 VT trong heap, cho phép pause/resume | 10 |
| **TCB (Thread Control Block)** | Cấu trúc dữ liệu kernel lưu trạng thái 1 OS thread (registers, PC, stack pointer, state) | 3 |
| **Syscall (system call)** | Lời gọi từ user space sang kernel để thực hiện hành động cần quyền cao hơn (I/O, network...) | 1, 6 |
| **DMA (Direct Memory Access)** | Cơ chế cho phép thiết bị ngoại vi (disk, NIC) đọc/viết RAM trực tiếp, không cần CPU copy từng byte | 1 |
| **Interrupt** | Tín hiệu phần cứng gửi tới CPU báo "1 việc đã xong" (vd I/O hoàn tất) | 1 |
| **PC (Program Counter)** | Register chứa địa chỉ instruction tiếp theo CPU sẽ thực thi | 1 |
| **Run queue / Ready queue** | Hàng đợi (mỗi core 1 cái) chứa các thread ở trạng thái `Ready`, chờ được scheduler chọn lên core | 5 |
| **Time-slice (quantum)** | Khoảng thời gian tối đa 1 thread được chạy liên tục trên core trước khi bị buộc nhường | 5 |
| **TASK_RUNNING / TASK_INTERRUPTIBLE / TASK_UNINTERRUPTIBLE** | Các trạng thái thread ở tầng kernel Linux | 5 |
| **`Thread.State`** | Enum trạng thái thread ở tầng JVM: `NEW, RUNNABLE, BLOCKED, WAITING, TIMED_WAITING, TERMINATED` | 6 |
| **`BLOCKED`** | Trạng thái PT chờ acquire 1 monitor lock (`synchronized`) | 6, 8 |
| **Monitor (monitor lock)** | Cơ chế lock gắn với mỗi object trong Java, dùng bởi `synchronized` | 8 |
| **`monitorenter` / `monitorexit`** | Bytecode instruction tương ứng với vào/ra khỏi block `synchronized` | 8 |
| **C-stack (native stack)** | Stack ở tầng native (OS thread), khác với Java stack mà JVM quản lý | 8 |
| **JEP 491** | Java Enhancement Proposal (Java 24) — fix pinning cho `synchronized` | 8 |
| **`ReentrantLock`** | Lock implement bằng Java (AQS), không pin VT | 8 |
| **AQS (AbstractQueuedSynchronizer)** | Framework nền tảng để xây các lock/synchronizer trong `java.util.concurrent` | 8 |
| **`LockSupport.park/unpark`** | API tầng thấp để tạm dừng/đánh thức 1 thread, dùng bởi AQS | 8 |
| **JNI (Java Native Interface)** | Cơ chế Java gọi code native (C/C++); 1 nguồn gây pinning VT | 8 |
| **ForkJoinPool** | Thread pool dùng cho `parallelStream`, `CompletableFuture` mặc định, và là nền của carrier pool | 9, 12, 13 |
| **`@Async`** | Annotation Spring chạy method bất đồng bộ trên thread pool riêng | 13 |
| **`CompletableFuture`** | API Java chạy/kết hợp các task bất đồng bộ, dùng để parallel hóa I/O | 13 |
| **`ThreadPoolTaskExecutor`** | Cấu hình thread pool của Spring cho `@Async` | 13 |
| **`RejectedExecutionHandler`** (AbortPolicy, CallerRunsPolicy, DiscardPolicy, DiscardOldestPolicy) | Chiến lược xử lý khi thread pool đầy | 13 |
| **HikariCP** | Connection pool JDBC mặc định của Spring Boot | 13, 14 |
| **I/O-bound / CPU-bound** | Phân loại workload: chủ yếu chờ I/O (network/disk) vs chủ yếu tính toán CPU | xuyên suốt |
| **Concurrency / Parallelism** | Xen kẽ xử lý nhiều task (có thể 1 core) / chạy thật cùng lúc (cần nhiều core) | 3, 13 |
| **Throughput / Latency** | Số request xử lý được trong 1 đơn vị thời gian / thời gian xử lý 1 request | 12, 15 |
| **NPTL (Native POSIX Thread Library)** | Thư viện thread của Linux, nền cho `pthread_create` | 3 |
| **SMT (Simultaneous Multithreading) / Hyper-threading** | Kỹ thuật 1 core vật lý xử lý như 2 logical core | 1 |