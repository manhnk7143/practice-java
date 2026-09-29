# R26025 — JPA Entities: GPU Virtualization Profile

> Port từ DDL gốc MLDL (3 bảng: `tae_gpu_virt_profile_mgmt`, `tae_gpu_virt_profile_mig_detail`, `tae_gpu_virt_profile_ts_detail`). 4 cột audit (`FIRST_REG_USER`, `FIRST_REG_TIME`, `LAST_UPD_USER`, `LAST_UPD_TIME`) không khai báo trực tiếp — kế thừa từ `CommonEntity` (giả định class audit chung sẵn có trong admin-be, dùng `@MappedSuperclass` + `@EntityListeners(AuditingEntityListener.class)` hoặc tương đương). **Bro cần verify tên field thật trong `CommonEntity` khớp với 4 cột trên (VD field có thể là `regUserId`/`createdBy` thay vì `firstRegUser` — điều chỉnh lại getter/setter nếu khác).**

Ràng buộc thật sự tồn tại trong DDL gốc (không có FK, không có UNIQUE, không có NOT NULL ngoài PK):

| Bảng | Ràng buộc |
|---|---|
| `tae_gpu_virt_profile_mgmt` | PK auto-increment `PROFILE_ID`; DEFAULT `'N'` cho `BUILTIN_PROFILE_YN`, `CONFIGMAP_APPLY_YN`, `DEL_YN` |
| `tae_gpu_virt_profile_mig_detail` | PK auto-increment `MIG_DETAIL_ID`; DEFAULT `'Y'` cho `MIG_ENABLED_YN`; `PROFILE_ID` không có FK khai báo |
| `tae_gpu_virt_profile_ts_detail` | PK auto-increment `TS_DETAIL_ID`; không có DEFAULT nào khác; `PROFILE_ID` không có FK khai báo |

---

## 1. GpuVirtualProfileMgmt

```java
package com.lgcns.admin.business.cluster.gpuvirtual.entity;

import com.lgcns.admin.framework.common.entity.CommonEntity;
import jakarta.persistence.*;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;
import lombok.experimental.SuperBuilder;

import java.time.LocalDateTime;

/**
 * GPU 가상화 프로필 관리 (GPU Virtualization Profile - master)
 * table: tae_gpu_virt_profile_mgmt
 */
@Entity
@Table(name = "tae_gpu_virt_profile_mgmt")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@SuperBuilder
public class GpuVirtualProfileMgmt extends CommonEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "PROFILE_ID")
    private Long profileId;

    @Column(name = "CLUSTER_ID", length = 64)
    private String clusterId;

    @Column(name = "PROFILE_TYPE_CD", length = 32)
    private String profileTypeCd;          // MIG / TS

    @Column(name = "PROFILE_NM", length = 128)
    private String profileNm;

    @Column(name = "PROFILE_DESC", length = 1024)
    private String profileDesc;

    @Column(name = "GPU_PRODUCT_CD", length = 32)
    private String gpuProductCd;

    @Column(name = "GPU_MEMORY")
    private Integer gpuMemory;

    @Column(name = "GPU_COUNT")
    private Integer gpuCount;              // MIG INDIVIDUAL only; null khi ALL

    @Column(name = "MIG_DEVICES_TYPE_CD", length = 32)
    private String migDevicesTypeCd;       // ALL / INDIVIDUAL

    @Column(name = "TS_MIG_STRATEGY_CD", length = 32)
    private String tsMigStrategyCd;        // NONE / SINGLE / MIXED

    @Builder.Default
    @Column(name = "BUILTIN_PROFILE_YN", length = 1, columnDefinition = "CHAR(1) DEFAULT 'N'")
    private String builtinProfileYn = "N";

    @Builder.Default
    @Column(name = "CONFIGMAP_APPLY_YN", length = 1, columnDefinition = "CHAR(1) DEFAULT 'N'")
    private String configmapApplyYn = "N";

    @Column(name = "CONFIGMAP_APPLY_TIME")
    private LocalDateTime configmapApplyTime;

    @Builder.Default
    @Column(name = "DEL_YN", length = 1, columnDefinition = "CHAR(1) DEFAULT 'N'")
    private String delYn = "N";
}
```

---

## 2. GpuVirtualProfileMigDetail

```java
package com.lgcns.admin.business.cluster.gpuvirtual.entity;

import com.lgcns.admin.framework.common.entity.CommonEntity;
import jakarta.persistence.*;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;
import lombok.experimental.SuperBuilder;

/**
 * GPU 가상화 MIG 프로필 상세 (MIG Profile - detail per device/card)
 * table: tae_gpu_virt_profile_mig_detail
 *
 * DEVICE_NO = "ALL" (Setting Unit = ALL) hoặc "0","1","2"... (Setting Unit = INDIVIDUAL, card index)
 * MIG_PROFILE_CD = tham chiếu common code (tbl_cmn_code, CODE_TYPE=MIGPROFILE) — KHÔNG phải FK sang profile khác
 * PROFILE_ID = tham chiếu tae_gpu_virt_profile_mgmt.PROFILE_ID — FK không khai báo trong DB, chỉ ràng buộc ở tầng service
 */
@Entity
@Table(name = "tae_gpu_virt_profile_mig_detail")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@SuperBuilder
public class GpuVirtualProfileMigDetail extends CommonEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "MIG_DETAIL_ID")
    private Long migDetailId;

    @Column(name = "PROFILE_ID")
    private Long profileId;

    @Column(name = "DEVICE_NO", length = 10)
    private String deviceNo;

    @Builder.Default
    @Column(name = "MIG_ENABLED_YN", length = 1, columnDefinition = "CHAR(1) DEFAULT 'Y'")
    private String migEnabledYn = "Y";

    @Column(name = "MIG_PROFILE_CD", length = 32)
    private String migProfileCd;

    @Column(name = "MIG_VIRT_COUNT")
    private Integer migVirtCount;
}
```

---

## 3. GpuVirtualProfileTsDetail

```java
package com.lgcns.admin.business.cluster.gpuvirtual.entity;

import com.lgcns.admin.framework.common.entity.CommonEntity;
import jakarta.persistence.*;
import lombok.AllArgsConstructor;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;
import lombok.experimental.SuperBuilder;

/**
 * GPU 가상화 Time-Slicing 프로필 상세 (Time-Slicing Profile - detail)
 * table: tae_gpu_virt_profile_ts_detail
 *
 * PROFILE_ID = tham chiếu tae_gpu_virt_profile_mgmt.PROFILE_ID — FK không khai báo trong DB
 * Không có DEFAULT nào trong DDL gốc (khác với 2 bảng kia)
 */
@Entity
@Table(name = "tae_gpu_virt_profile_ts_detail")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@SuperBuilder
public class GpuVirtualProfileTsDetail extends CommonEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "TS_DETAIL_ID")
    private Long tsDetailId;

    @Column(name = "PROFILE_ID")
    private Long profileId;

    @Column(name = "RENAME_BY_DEFAULT_YN", length = 1)
    private String renameByDefaultYn;      // Y -> nvidia.com/gpu.shared, N -> nvidia.com/gpu

    @Column(name = "RESOURCE_NM", length = 128)
    private String resourceNm;

    @Column(name = "RESOURCE_REPLICA")
    private Integer resourceReplica;       // 2 - 8
}
```

---

## 4. Ghi chú cần verify trước khi merge

1. **`CommonEntity` là giả định** — chưa confirm class này tồn tại trong admin-be, tên field, package, hay cơ chế audit tự động (`@EntityListeners(AuditingEntityListener.class)` + `@CreatedBy`/`@LastModifiedBy`/`@CreatedDate`/`@LastModifiedDate`) có khớp 4 cột `FIRST_REG_USER/TIME`, `LAST_UPD_USER/TIME` hay không. Nếu admin-be dùng annotation Spring Data JPA Auditing chuẩn thì cần đảm bảo `@Column(name=...)` mapping đúng tên cột viết hoa.
2. Đã dùng `@SuperBuilder` thay `@Builder` (bắt buộc khi entity con kế thừa field từ class cha có `@Builder`/`@SuperBuilder`) — nếu `CommonEntity` không dùng `@SuperBuilder`, cần đổi lại thành constructor thường hoặc Builder riêng.
3. `PROFILE_ID` ở 2 bảng detail giữ nguyên kiểu `Long`, không map `@ManyToOne` — cố ý giữ flat vì service logic port từ MLDL là "xoá hết detail cũ, insert lại toàn bộ" mỗi lần update profile.
4. DDL không có `NOT NULL` ở bất kỳ cột nào ngoài PK — giữ nguyên, không tự thêm `nullable = false`.
5. `columnDefinition = "CHAR(1) DEFAULT '...'"` viết theo cú pháp MySQL gốc — nếu admin-be chạy PostgreSQL, cú pháp CHAR(1) vẫn hợp lệ nhưng cần double-check qua migration tool (Flyway/Liquibase) đang dùng, tránh Hibernate tự ddl-auto sai kiểu.
