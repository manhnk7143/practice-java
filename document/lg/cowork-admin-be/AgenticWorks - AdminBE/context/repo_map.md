# repo_map.md — admin-be

> Generated: 2026-07-01  
> Stack: Spring Boot / Java / JPA + MyBatis / PostgreSQL  
> Base package: `com.lgcns.admin`

---

## 1. Cấu trúc module chính

| Module | Package path | Chức năng |
|--------|-------------|-----------|
| **about** | `business/about` | Thông tin hệ thống (version, build info) |
| **analyst** | `business/analyst` | Quản lý Analysis Framework, Analysis Image, Multilingual, Project, Train |
| **board/notice** | `business/board/notice` | Bảng tin thông báo (Notice) |
| **business/site** | `business/business/site` | Quản lý Business Site (Factory) |
| **cloud/param** | `business/cloud/param` | Cloud parameter |
| **cluster** | `business/cluster` | Quản lý Cluster, Gateway, Ingress, Node, Secret, VM Image, Config Map |
| **code** | `business/code` | Quản lý Common Code (tbl_cmn_code) |
| **configmap** | `business/configmap` | Quản lý ConfigMap trên Kubernetes |
| **dashboard** | `business/dashboard` | Dashboard: Disk Usage, Resource Metering, Error Resource |
| **dataversion** | `business/dataversion` | Quản lý phiên bản dữ liệu (data version) |
| **dbcluster** | `business/dbcluster` | Quản lý DB Cluster (KL DB/Vector Store) |
| **dictionary** | `business/dictionary` | Từ điển nhãn (labeling dictionary) |
| **event** | `business/event` | Event thông báo hệ thống (operating event) |
| **history** | `business/history` | Lịch sử: operating event, user access, login, batch, dataset use, approval |
| **inference/key** | `business/inference/key` | Quản lý Inference Auth Key |
| **kl** | `business/kl` | KL (Knowledge Library): advance parser, auth group, collector, mgmt, pipeline, project, personal |
| **log** | `business/log` | Ghi log kết nối user |
| **manager/inference** | `business/manager/inference` | Inference Proxy & Serving quản lý |
| **menu** | `business/menu` | Quản lý Menu, Menu Group |
| **mymenu** | `business/mymenu` | My Menu (cá nhân hóa menu) |
| **node** | `business/node` | Quản lý Node Group, Node Selector |
| **notify** | `business/notify` | Notification (task, method, member) |
| **resource** | `business/resource` | Instance Type, Metering, Monitoring, NodePort, Quota, SKU, Spec, Pod State, Status, Usage |
| **scheduler** | `business/scheduler` | Quartz Job, Quartz History, K8s Job |
| **security** | `business/security` | API Key, Authentication, Authorization, External API Key, IP Band |
| **setting** | `business/setting` | Approval flow, KPI |
| **standardnodelabelmgmt** | `business/standardnodelabelmgmt` | Standard Node Label Management |
| **system/configuration** | `business/system/configuration` | System Configuration |
| **time** | `business/time` | Timezone management |
| **user** | `business/user` | User Info, User Group |

---

## 2. API Endpoints

### 2.1 Public API (`/v1/api/...`)

#### About
| Method | Path | Controller | Method name |
|--------|------|-----------|-------------|
| GET | `/v1/api/admin/about/all` | `AboutController` | getAll |

#### Analyst — Analysis Framework
| Method | Path | Controller | Method name |
|--------|------|-----------|-------------|
| POST | `/v1/api/analysis/framework/list` | `FrameworkController` | list |
| POST | `/v1/api/analysis/framework/get` | `FrameworkController` | get |
| POST | `/v1/api/analysis/framework/create` | `FrameworkController` | create |
| POST | `/v1/api/analysis/framework/update` | `FrameworkController` | update |
| POST | `/v1/api/analysis/framework/download-list` | `FrameworkController` | downloadList |
| POST | `/v1/api/analysis/framework/initialize` | `FrameworkController` | initialize |

#### Analyst — Analysis Image
| Method | Path | Controller | Method name |
|--------|------|-----------|-------------|
| POST | `/v1/api/analysis/framework-image/list` | `AnalysisImageController` | list |
| GET | `/v1/api/analysis/framework-image/{analysisEnvImgId}` | `AnalysisImageController` | get |
| POST | `/v1/api/analysis/framework-image/create` | `AnalysisImageController` | create |
| POST | `/v1/api/analysis/framework-image/update` | `AnalysisImageController` | update |
| POST | `/v1/api/analysis/framework-image/delete` | `AnalysisImageController` | delete |
| POST | `/v1/api/analysis/framework-image/get-file-list` | `AnalysisImageController` | getFileList |
| POST | `/v1/api/analysis/framework-image/get-default-probe` | `AnalysisImageController` | getDefaultProbe |

#### Analyst — Multilingual
| Method | Path | Controller | Method name |
|--------|------|-----------|-------------|
| POST | `/v1/api/analysis/multilingual/list` | `MultilingualController` | list |
| POST | `/v1/api/analysis/multilingual/get` | `MultilingualController` | get |
| ANY | `/v1/api/analysis/multilingual/get-code-list` | `MultilingualController` | getCodeList |
| POST | `/v1/api/analysis/multilingual/update` | `MultilingualController` | update |
| POST | `/v1/api/analysis/multilingual/delete` | `MultilingualController` | delete |
| POST | `/v1/api/analysis/multilingual/create` | `MultilingualController` | create |

#### Analyst — Project
| Method | Path | Controller | Method name |
|--------|------|-----------|-------------|
| POST | `/v1/api/project/list` | `ProjectEtcController` | list |

#### Board — Notice
| Method | Path | Controller | Method name |
|--------|------|-----------|-------------|
| POST | `/v1/api/board/notice/list` | `NoticeController` | list |
| POST | `/v1/api/board/notice/download-list` | `NoticeController` | downloadList |
| GET | `/v1/api/board/notice/{noticeId}` | `NoticeController` | get |
| POST | `/v1/api/board/notice/create` | `NoticeController` | create |
| POST | `/v1/api/board/notice/update` | `NoticeController` | update |
| POST | `/v1/api/board/notice/upload-files` | `NoticeController` | uploadFiles |
| POST | `/v1/api/board/notice/delete` | `NoticeController` | delete |
| POST | `/v1/api/board/notice/insert-multilingual` | `NoticeController` | insertMultilingual |
| POST | `/v1/api/board/notice/get-multilingual` | `NoticeController` | getMultilingual |
| POST | `/v1/api/board/notice/update-multilingual` | `NoticeController` | updateMultilingual |
| POST | `/v1/api/board/notice/delete-multilingual` | `NoticeController` | deleteMultilingual |
| POST | `/v1/api/board/notice/get-multilingual-list` | `NoticeController` | getMultilingualList |
| GET | `/v1/api/board/notice/download-file/{fileId}` | `NoticeController` | downloadFile |

#### Business Site
| Method | Path | Controller | Method name |
|--------|------|-----------|-------------|
| POST | `/v1/api/business-site/list` | `BusinessSiteController` | list |
| POST | `/v1/api/business-site/create` | `BusinessSiteController` | create |
| POST | `/v1/api/business-site/delete` | `BusinessSiteController` | delete |
| GET | `/v1/api/business-site/{factoryId}` | `BusinessSiteController` | get |
| POST | `/v1/api/business-site/update` | `BusinessSiteController` | update |
| GET | `/v1/api/business-site/member/{factoryId}` | `BusinessSiteController` | getMembers |
| POST | `/v1/api/business-site/member/create` | `BusinessSiteController` | createMember |
| POST | `/v1/api/business-site/member/delete` | `BusinessSiteController` | deleteMember |

#### Cluster
| Method | Path | Controller | Method name |
|--------|------|-----------|-------------|
| POST | `/v1/api/cluster/list` | `ClusterController` | list |
| GET | `/v1/api/cluster/{clusterId}` | `ClusterController` | get |
| POST | `/v1/api/cluster/create` | `ClusterController` | create |
| POST | `/v1/api/cluster/update` | `ClusterController` | update |
| POST | `/v1/api/cluster/delete` | `ClusterController` | delete |
| POST | `/v1/api/cluster/property/get` | `ClusterController` | getProperty |
| POST | `/v1/api/cluster/property/upsert` | `ClusterController` | upsertProperty |
| POST | `/v1/api/cluster/property/list` | `ClusterController` | listProperty |
| POST | `/v1/api/cluster/property/delete` | `ClusterController` | deleteProperty |
| POST | `/v1/api/cluster/update-kube-config` | `ClusterController` | updateKubeConfig |
| GET | `/v1/api/cluster/{clusterId}/kube-config` | `ClusterController` | getKubeConfig |
| POST | `/v1/api/cluster/vm-image/list` | `ClusterController` | listVmImage |
| GET | `/v1/api/cluster/vm-image/{imageId}` | `ClusterController` | getVmImage |
| POST | `/v1/api/cluster/vm-image/create` | `ClusterController` | createVmImage |
| POST | `/v1/api/cluster/vm-image/update` | `ClusterController` | updateVmImage |
| POST | `/v1/api/cluster/vm-image/delete` | `ClusterController` | deleteVmImage |
| POST | `/v1/api/cluster/secret/list` | `ClusterController` | listSecret |
| GET | `/v1/api/cluster/secret/{secretId}` | `ClusterController` | getSecret |
| POST | `/v1/api/cluster/secret/create` | `ClusterController` | createSecret |
| POST | `/v1/api/cluster/secret/update` | `ClusterController` | updateSecret |
| POST | `/v1/api/cluster/secret/delete` | `ClusterController` | deleteSecret |
| POST | `/v1/api/cluster/node/list` | `ClusterController` | listNode |
| POST | `/v1/api/cluster/node/get` | `ClusterController` | getNode |
| POST | `/v1/api/cluster/node-label/upsert` | `ClusterController` | upsertNodeLabel |
| GET | `/v1/api/cluster/{clusterId}/get-ingress` | `ClusterController` | getIngress |
| POST | `/v1/api/cluster/update-ingress` | `ClusterController` | updateIngress |
| POST | `/v1/api/cluster/{clusterId}/update-allocatable-node-ports` | `ClusterController` | updateAllocatableNodePorts |
| POST | `/v1/api/cluster/create-ingress` | `ClusterController` | createIngress |
| POST | `/v1/api/cluster/config-map/list` | `ClusterController` | listConfigMap |
| POST | `/v1/api/cluster/create-default-configmap` | `ClusterController` | createDefaultConfigmap |
| GET | `/v1/api/cluster/config-map/{confId}` | `ClusterController` | getConfigMap |
| POST | `/v1/api/cluster/config-map/update` | `ClusterController` | updateConfigMap |
| POST | `/v1/api/cluster/check-https-on` | `ClusterController` | checkHttpsOn |
| POST | `/v1/api/cluster/get-inference-clusters` | `ClusterController` | getInferenceClusters |
| POST | `/v1/api/cluster/get-node-label` | `ClusterController` | getNodeLabel |
| GET | `/v1/api/cluster/retrieve-comp-cluster-list` | `ClusterController` | retrieveCompClusterList |
| POST | `/v1/api/cluster/retrieve-cluster-info` | `ClusterController` | retrieveClusterInfo |
| POST | `/v1/api/cluster/connection-test/cluster-manager` | `ClusterController` | connectionTestClusterManager |
| POST | `/v1/api/cluster/connection-test/keycloak` | `ClusterController` | connectionTestKeycloak |
| POST | `/v1/api/cluster/gateway/list` | `ClusterController` | listGateway |
| GET | `/v1/api/cluster/gateway/{gatewayId}` | `ClusterController` | getGateway |
| POST | `/v1/api/cluster/gateway/create` | `ClusterController` | createGateway |
| POST | `/v1/api/cluster/gateway/update` | `ClusterController` | updateGateway |
| POST | `/v1/api/cluster/gateway/delete` | `ClusterController` | deleteGateway |
| POST | `/v1/api/cluster/gateway-listener/list` | `ClusterController` | listGatewayListener |
| GET | `/v1/api/cluster/gateway-listener/{gatewayListenerId}` | `ClusterController` | getGatewayListener |
| POST | `/v1/api/cluster/gateway-listener/get-port` | `ClusterController` | getGatewayListenerPort |
| POST | `/v1/api/cluster/gateway-listener/create` | `ClusterController` | createGatewayListener |
| POST | `/v1/api/cluster/gateway-listener/delete` | `ClusterController` | deleteGatewayListener |
| POST | `/v1/api/cluster/gateway-listener/update` | `ClusterController` | updateGatewayListener |

#### Code
| Method | Path | Controller | Method name |
|--------|------|-----------|-------------|
| POST | `/v1/api/code/list` | `CodeController` | list |
| GET | `/v1/api/code/platform/list/{optCodeOne}` | `CodeController` | platformList |
| POST | `/v1/api/code/upload-template` | `CodeController` | uploadTemplate |
| POST | `/v1/api/code/download-list` | `CodeController` | downloadList |
| POST | `/v1/api/code/create` | `CodeController` | create |
| POST | `/v1/api/code/get` | `CodeController` | get |
| POST | `/v1/api/code/update` | `CodeController` | update |
| POST | `/v1/api/code/delete` | `CodeController` | delete |
| POST | `/v1/api/code/create-multilingual` | `CodeController` | createMultilingual |
| POST | `/v1/api/code/get-multilingual` | `CodeController` | getMultilingual |
| POST | `/v1/api/code/update-multilingual` | `CodeController` | updateMultilingual |
| POST | `/v1/api/code/delete-multilingual` | `CodeController` | deleteMultilingual |
| POST | `/v1/api/code/get-multilingual-list` | `CodeController` | getMultilingualList |
| POST | `/v1/api/code/upload-multilingual-template` | `CodeController` | uploadMultilingualTemplate |
| POST | `/v1/api/code/download-multilingual-list` | `CodeController` | downloadMultilingualList |
| POST | `/v1/api/code/get-system-directory-list` | `CodeController` | getSystemDirectoryList |
| GET | `/v1/api/code/platform-codes` | `CodeController` | getPlatformCodes |

#### Dashboard — Disk Usage
| Method | Path | Controller | Method name |
|--------|------|-----------|-------------|
| POST | `/v1/api/dashboard/disk/usage/get-total` | `DiskUsageController` | getTotal |
| POST | `/v1/api/dashboard/disk/usage/get-by-weekly` | `DiskUsageController` | getByWeekly |
| POST | `/v1/api/dashboard/disk/usage/get-by-project` | `DiskUsageController` | getByProject |

#### Dashboard — Resource Metering
| Method | Path | Controller | Method name |
|--------|------|-----------|-------------|
| POST | `/v1/api/dashboard/resource/metering/get-resource-onp` | `AdminResourceMeteringController` | getOnpResource |
| POST | `/v1/api/dashboard/resource/metering/get-resource-ond` | `AdminResourceMeteringController` | getOndResource |
| POST | `/v1/api/dashboard/resource/environment/download-list-running-env` | `AdminResourceMeteringController` | downloadRunningEnv |
| POST | `/v1/api/dashboard/resource/environment/get-list-running-env` | `AdminResourceMeteringController` | getRunningEnvList |

#### Dashboard — Error Resource
| Method | Path | Controller | Method name |
|--------|------|-----------|-------------|
| GET | `/v1/api/dashboard/resource/error/{clusterId}/count` | `ErrorResourceController` | count |
| GET | `/v1/api/dashboard/resource/error/{clusterId}/get-error-analysis-env` | `ErrorResourceController` | getErrorAnalysisEnv |
| GET | `/v1/api/dashboard/resource/error/{clusterId}/get-error-inference-env` | `ErrorResourceController` | getErrorInferenceEnv |
| GET | `/v1/api/dashboard/resource/error/{clusterId}/count-action-required` | `ErrorResourceController` | countActionRequired |
| GET | `/v1/api/dashboard/resource/error/{clusterId}/get-inspect-instances` | `ErrorResourceController` | getInspectInstances |
| GET | `/v1/api/dashboard/resource/error/{clusterId}/get-auto-delete-instances` | `ErrorResourceController` | getAutoDeleteInstances |
| GET | `/v1/api/dashboard/resource/error/{clusterId}/get-anomaly-instances` | `ErrorResourceController` | getAnomalyInstances |

#### DB Cluster
| Method | Path | Controller | Method name |
|--------|------|-----------|-------------|
| POST | `/v1/api/db-cluster/search-db-cluster-list` | `DbClusterController` | searchList |
| GET | `/v1/api/db-cluster/search-db-cluster-main-list` | `DbClusterController` | searchMainList |
| GET | `/v1/api/db-cluster/search-db-cluster-detail` | `DbClusterController` | searchDetail |
| POST | `/v1/api/db-cluster/create-db-cluster` | `DbClusterController` | create |
| POST | `/v1/api/db-cluster/delete-db-cluster` | `DbClusterController` | delete |
| GET | `/v1/api/db-cluster/get-db-cluster-info` | `DbClusterController` | getInfo |
| GET | `/v1/api/db-cluster/get-cluster-list` | `DbClusterController` | getClusterList |
| POST | `/v1/api/db-cluster/db-connect-test` | `DbClusterController` | dbConnectTest |
| POST | `/v1/api/db-cluster/get-db-data` | `DbClusterController` | getDbData |
| GET | `/v1/api/db-cluster/get-installed-db-resource` | `DbClusterController` | getInstalledDbResource |

#### Dictionary
| Method | Path | Controller | Method name |
|--------|------|-----------|-------------|
| POST | `/v1/api/dictionary/list` | `DictionaryController` | list |
| POST | `/v1/api/dictionary/create` | `DictionaryController` | create |
| POST | `/v1/api/dictionary/get` | `DictionaryController` | get |
| POST | `/v1/api/dictionary/update` | `DictionaryController` | update |
| POST | `/v1/api/dictionary/delete` | `DictionaryController` | delete |
| POST | `/v1/api/dictionary/download` | `DictionaryController` | download |
| POST | `/v1/api/dictionary/upload` | `DictionaryController` | upload |
| POST | `/v1/api/dictionary/apply` | `DictionaryController` | apply |
| POST | `/v1/api/dictionary/retrieve-label-by-code` | `DictionaryController` | retrieveLabelByCode |

#### Health Check
| Method | Path | Controller | Method name |
|--------|------|-----------|-------------|
| GET | `/v1/api/healthcheck` | `HealthCheckController` | healthcheck |

#### History
| Method | Path | Controller | Method name |
|--------|------|-----------|-------------|
| POST | `/v1/api/history/operating-event/list` | `HistoryController` | operatingEventList |
| GET | `/v1/api/history/operating-event/{eventId}` | `HistoryController` | operatingEventGet |
| POST | `/v1/api/history/user-access/list` | `HistoryController` | userAccessList |
| POST | `/v1/api/history/login-access/list` | `HistoryController` | loginAccessList |
| POST | `/v1/api/history/login-access/download` | `HistoryController` | loginAccessDownload |
| POST | `/v1/api/history/user-batch/list` | `HistoryController` | userBatchList |
| POST | `/v1/api/history/dataset-use/list` | `HistoryController` | datasetUseList |
| POST | `/v1/api/history/approval-change/list` | `HistoryController` | approvalChangeList |
| POST | `/v1/api/history/approver-change/list` | `HistoryController` | approverChangeList |
| POST | `/v1/api/history/quartz-job-execution/list` | `HistoryController` | quartzJobExecutionList |

#### Inference Auth Key
| Method | Path | Controller | Method name |
|--------|------|-----------|-------------|
| POST | `/v1/api/inference/auth-keys/list` | `InferAuthKeyController` | list |
| GET | `/v1/api/inference/auth-keys/{inferAuthKeyId}/detail` | `InferAuthKeyController` | detail |
| POST | `/v1/api/inference/auth-keys/create` | `InferAuthKeyController` | create |
| POST | `/v1/api/inference/auth-keys/{inferAuthKeyId}/refresh` | `InferAuthKeyController` | refresh |
| POST | `/v1/api/inference/auth-keys/{inferAuthKeyId}/rotate-secret` | `InferAuthKeyController` | rotateSecret |
| POST | `/v1/api/inference/auth-keys/sync-auth-manager` | `InferAuthKeyController` | syncAuthManager |
| POST | `/v1/api/inference/auth-keys/{inferAuthKeyId}/update` | `InferAuthKeyController` | update |
| POST | `/v1/api/inference/auth-keys/{inferAuthKeyId}/delete` | `InferAuthKeyController` | delete |

#### Inference Proxy
| Method | Path | Controller | Method name |
|--------|------|-----------|-------------|
| POST | `/v1/api/inference/proxy/create` | `InferenceProxyController` | create |

#### Inference Serving
| Method | Path | Controller | Method name |
|--------|------|-----------|-------------|
| POST | `/v1/api/inference/serving/list` | `ServingController` | list |
| POST | `/v1/api/inference/serving/{inferSvcId}` | `ServingController` | detail |
| POST | `/v1/api/inference/serving/get-Inference-image-detail` | `ServingController` | getImageDetail |

#### Menu
| Method | Path | Controller | Method name |
|--------|------|-----------|-------------|
| POST | `/v1/api/menu/init` | `MenuController` | init |
| POST | `/v1/api/menu/get-awx-menu-list` | `MenuController` | getAwxMenuList |
| POST | `/v1/api/menu/group/list` | `MenuController` | groupList |
| POST | `/v1/api/menu/group/create` | `MenuController` | groupCreate |
| GET | `/v1/api/menu/group/{menuGroupId}` | `MenuController` | groupGet |
| POST | `/v1/api/menu/group/update` | `MenuController` | groupUpdate |
| POST | `/v1/api/menu/group/delete` | `MenuController` | groupDelete |
| POST | `/v1/api/menu/list` | `MenuController` | list |
| GET | `/v1/api/menu/location/dropdown-list` | `MenuController` | locationDropdownList |
| GET | `/v1/api/menu/{menuId}` | `MenuController` | get |
| POST | `/v1/api/menu/update` | `MenuController` | update |
| POST | `/v1/api/menu/get-multilingual-list` | `MenuController` | getMultilingualList |
| POST | `/v1/api/menu/get-multilingual` | `MenuController` | getMultilingual |
| POST | `/v1/api/menu/insert-multilingual` | `MenuController` | insertMultilingual |
| POST | `/v1/api/menu/update-multilingual` | `MenuController` | updateMultilingual |
| POST | `/v1/api/menu/delete-multilingual` | `MenuController` | deleteMultilingual |
| GET | `/v1/api/menu/get-as-tree` | `MenuController` | getAsTree |
| POST | `/v1/api/menu/group/get-menus` | `MenuController` | groupGetMenus |
| POST | `/v1/api/menu/group/update-menus` | `MenuController` | groupUpdateMenus |
| POST | `/v1/api/menu/group/get-user-groups` | `MenuController` | groupGetUserGroups |
| POST | `/v1/api/menu/group/assign-user-group` | `MenuController` | groupAssignUserGroup |
| POST | `/v1/api/menu/group/remove-user-group` | `MenuController` | groupRemoveUserGroup |

#### My Menu
| Method | Path | Controller | Method name |
|--------|------|-----------|-------------|
| GET | `/v1/api/my-menu/list` | `MyMenuController` | list |
| GET | `/v1/api/my-menu/{menuId}` | `MyMenuController` | get |
| POST | `/v1/api/my-menu` | `MyMenuController` | create |
| POST | `/v1/api/my-menu/list` | `MyMenuController` | postList |
| POST | `/v1/api/my-menu/{menuId}/update` | `MyMenuController` | update |
| POST | `/v1/api/my-menu/update` | `MyMenuController` | updateAll |
| POST | `/v1/api/my-menu/{menuId}/delete` | `MyMenuController` | delete |
| POST | `/v1/api/my-menu/delete` | `MyMenuController` | deleteAll |

#### Node — Node Group
| Method | Path | Controller | Method name |
|--------|------|-----------|-------------|
| POST | `/v1/api/node/nodegroup/admin/list` | `NodeGroupController` | adminList |
| POST | `/v1/api/node/nodegroup/list` | `NodeGroupController` | list |
| GET | `/v1/api/node/nodegroup/{nodeGroupId}` | `NodeGroupController` | get |
| POST | `/v1/api/node/nodegroup/create` | `NodeGroupController` | create |
| POST | `/v1/api/node/nodegroup/update` | `NodeGroupController` | update |
| POST | `/v1/api/node/nodegroup/delete` | `NodeGroupController` | delete |
| GET | `/v1/api/node/nodegroup/project/{projectId}` | `NodeGroupController` | getByProject |
| GET | `/v1/api/node/nodegroup/affinity/{nodeGroupId}` | `NodeGroupController` | getAffinity |
| POST | `/v1/api/node/nodegroup/env-id` | `NodeGroupController` | getByEnvId |
| GET | `/v1/api/node/nodegroup/default/cluster/{clusterId}` | `NodeGroupController` | getDefaultByCluster |
| POST | `/v1/api/node/nodegroup/update/by-project` | `NodeGroupController` | updateByProject |

#### Node — Node Selector
| Method | Path | Controller | Method name |
|--------|------|-----------|-------------|
| POST | `/v1/api/node/nodeselector/get-standard-node-label` | `NodeSelectorController` | getStandardNodeLabel |

#### Resource — Instance Type
| Method | Path | Controller | Method name |
|--------|------|-----------|-------------|
| POST | `/v1/api/resource/instance-type/list` | `InstanceTypeController` | list |
| POST | `/v1/api/resource/instance-type/get` | `InstanceTypeController` | get |
| POST | `/v1/api/resource/instance-type/create` | `InstanceTypeController` | create |
| POST | `/v1/api/resource/instance-type/update` | `InstanceTypeController` | update |
| POST | `/v1/api/resource/instance-type/delete` | `InstanceTypeController` | delete |
| POST | `/v1/api/resource/instance-type/get-list-price` | `InstanceTypeController` | getListPrice |

#### Resource — Metering
| Method | Path | Controller | Method name |
|--------|------|-----------|-------------|
| POST | `/v1/api/resource/metering/on-premise/list` | `ResourceMeteringController` | onPremiseList |
| POST | `/v1/api/resource/metering/on-demand/list` | `ResourceMeteringController` | onDemandList |
| POST | `/v1/api/resource/metering/on-premise/download-list` | `ResourceMeteringController` | onPremiseDownload |
| POST | `/v1/api/resource/metering/on-demand/download-list` | `ResourceMeteringController` | onDemandDownload |
| POST | `/v1/api/resource/metering/on-demand/group-list` | `ResourceMeteringController` | onDemandGroupList |

#### Resource — Monitoring
| Method | Path | Controller | Method name |
|--------|------|-----------|-------------|
| POST | `/v1/api/resource/monitoring/get-total-usage` | `ResourceMonitorController` | getTotalUsage |
| POST | `/v1/api/resource/monitoring/get-disk-usage` | `ResourceMonitorController` | getDiskUsage |
| POST | `/v1/api/resource/monitoring/get-node-usage` | `ResourceMonitorController` | getNodeUsage |
| POST | `/v1/api/resource/monitoring/node/get-list-resource-usage` | `ResourceMonitorController` | getNodeListResourceUsage |
| POST | `/v1/api/resource/monitoring/pod/get-list-resource-usage` | `ResourceMonitorController` | getPodListResourceUsage |
| POST | `/v1/api/resource/monitoring/node/get-gpu-usage` | `ResourceMonitorController` | getNodeGpuUsage |

#### Resource — Quota
| Method | Path | Controller | Method name |
|--------|------|-----------|-------------|
| POST | `/v1/api/resource/quota/on-premise/list` | `ResourceQuotaController` | onPremiseList |
| POST | `/v1/api/resource/quota/on-demand/list` | `ResourceQuotaController` | onDemandList |
| POST | `/v1/api/resource/quota/on-premise/get` | `ResourceQuotaController` | onPremiseGet |
| POST | `/v1/api/resource/quota/on-demand/get` | `ResourceQuotaController` | onDemandGet |
| POST | `/v1/api/resource/quota/on-premise/update` | `ResourceQuotaController` | onPremiseUpdate |
| POST | `/v1/api/resource/quota/on-demand/update` | `ResourceQuotaController` | onDemandUpdate |
| POST | `/v1/api/resource/spec/get-onp-default-quota` | `ResourceQuotaController` | getOnpDefaultQuota |

#### Resource — SKU
| Method | Path | Controller | Method name |
|--------|------|-----------|-------------|
| POST | `/v1/api/resource/sku/list` | `ResourceSkuController` | list |
| GET | `/v1/api/resource/sku/{skuId}` | `ResourceSkuController` | get |
| POST | `/v1/api/resource/sku/create` | `ResourceSkuController` | create |
| POST | `/v1/api/resource/sku/update` | `ResourceSkuController` | update |

#### Resource — Spec
| Method | Path | Controller | Method name |
|--------|------|-----------|-------------|
| POST | `/v1/api/resource/spec/get-list-resource-quota` | `ResourceSpecController` | getListResourceQuota |
| POST | `/v1/api/resource/spec/get-resource-quota-detail` | `ResourceSpecController` | getResourceQuotaDetail |
| POST | `/v1/api/resource/spec/update-resource-quota` | `ResourceSpecController` | updateResourceQuota |

#### Resource — Pod State
| Method | Path | Controller | Method name |
|--------|------|-----------|-------------|
| POST | `/v1/api/resource/state/pod/list` | `EnvironmentPodStateController` | list |
| POST | `/v1/api/resource/state/pod/get` | `EnvironmentPodStateController` | get |
| POST | `/v1/api/resource/state/pod/get-yaml` | `EnvironmentPodStateController` | getYaml |
| POST | `/v1/api/resource/state/pod/get-event` | `EnvironmentPodStateController` | getEvent |

#### Resource — Instance Status (Incon)
| Method | Path | Controller | Method name |
|--------|------|-----------|-------------|
| POST | `/v1/api/resource/instance-incon/list` | `ResourceStatusController` | list |
| POST | `/v1/api/resource/instance-incon/history/list` | `ResourceStatusController` | historyList |
| POST | `/v1/api/resource/instance-incon/status/update` | `ResourceStatusController` | statusUpdate |
| POST | `/v1/api/resource/instance-incon/delete` | `ResourceStatusController` | delete |

#### Resource — Usage
| Method | Path | Controller | Method name |
|--------|------|-----------|-------------|
| POST | `/v1/api/resource/usage/list` | `ResourceActualUsageController` | list |
| POST | `/v1/api/resource/usage/list-aggregated-by-times` | `ResourceActualUsageController` | listAggregatedByTimes |
| POST | `/v1/api/resource/usage/download-list` | `ResourceActualUsageController` | downloadList |
| POST | `/v1/api/resource/usage/download-list-aggregated-by-times` | `ResourceActualUsageController` | downloadListAggregated |
| POST | `/v1/api/resource/usage/get-node-usage` | `ResourceActualUsageController` | getNodeUsage |
| POST | `/v1/api/resource/usage/get-instance-usage` | `ResourceActualUsageController` | getInstanceUsage |
| POST | `/v1/api/resource/usage/get-low-usage-analysis-env` | `ResourceActualUsageController` | getLowUsageAnalysisEnv |
| POST | `/v1/api/resource/usage/get-high-usage-inference-env` | `ResourceActualUsageController` | getHighUsageInferenceEnv |

#### Scheduler — K8s Job
| Method | Path | Controller | Method name |
|--------|------|-----------|-------------|
| POST | `/v1/api/scheduler/k8sjob/list` | `K8sJobController` | list |
| POST | `/v1/api/scheduler/k8sjob/update` | `K8sJobController` | update |

#### Scheduler — Quartz History
| Method | Path | Controller | Method name |
|--------|------|-----------|-------------|
| POST | `/v1/api/scheduler/quartz-job/get-history` | `QuartzHistoryController` | getHistory |
| POST | `/v1/api/scheduler/quartz-job/trigger/get-history` | `QuartzHistoryController` | getTriggerHistory |

#### Scheduler — Quartz Job
| Method | Path | Controller | Method name |
|--------|------|-----------|-------------|
| POST | `/v1/api/scheduler/quartz-job/list` | `QuartzJobController` | list |
| POST | `/v1/api/scheduler/quartz-job/create` | `QuartzJobController` | create |
| POST | `/v1/api/scheduler/quartz-job/update` | `QuartzJobController` | update |
| POST | `/v1/api/scheduler/quartz-job/get` | `QuartzJobController` | get |
| POST | `/v1/api/scheduler/quartz-job/delete` | `QuartzJobController` | delete |
| GET | `/v1/api/scheduler/quartz-job/check-job-create-enable` | `QuartzJobController` | checkJobCreateEnable |
| GET | `/v1/api/scheduler/quartz-job/reschedule-abnormal-jobs` | `QuartzJobController` | rescheduleAbnormalJobs |
| POST | `/v1/api/scheduler/quartz-job/execute-job-manually` | `QuartzJobController` | executeJobManually |
| POST | `/v1/api/scheduler/quartz-job/trigger/list` | `QuartzJobController` | triggerList |
| POST | `/v1/api/scheduler/quartz-job/trigger/get` | `QuartzJobController` | triggerGet |
| POST | `/v1/api/scheduler/quartz-job/trigger/create` | `QuartzJobController` | triggerCreate |
| POST | `/v1/api/scheduler/quartz-job/trigger/update` | `QuartzJobController` | triggerUpdate |
| POST | `/v1/api/scheduler/quartz-job/trigger/delete` | `QuartzJobController` | triggerDelete |
| POST | `/v1/api/scheduler/quartz-job/trigger/check-job-tobe-deleted` | `QuartzJobController` | checkJobToBeDeleted |

#### Security — API Key
| Method | Path | Controller | Method name |
|--------|------|-----------|-------------|
| POST | `/v1/api/security/apikey/list` | `ApiKeyController` | list |
| POST | `/v1/api/security/apikey/create` | `ApiKeyController` | create |
| POST | `/v1/api/security/apikey/get` | `ApiKeyController` | get |
| POST | `/v1/api/security/apikey/update` | `ApiKeyController` | update |
| POST | `/v1/api/security/apikey/delete` | `ApiKeyController` | delete |
| POST | `/v1/api/security/apikey/generate` | `ApiKeyController` | generate |

#### Security — Authentication
| Method | Path | Controller | Method name |
|--------|------|-----------|-------------|
| POST | `/v1/api/authentication/authenticate` | `AuthenticationController` | authenticate |
| POST | `/v1/api/authentication/refresh-token` | `AuthenticationController` | refreshToken |
| GET | `/v1/api/authentication/oauth2/authorization/keycloak` | `AuthenticationController` | oauth2AuthorizationKeycloak |
| POST | `/v1/api/authentication/oauth2/code/keycloak` | `AuthenticationController` | oauth2CodeKeycloakPost |
| GET | `/v1/api/authentication/oauth2/code/keycloak` | `AuthenticationController` | oauth2CodeKeycloakGet |
| POST | `/v1/api/authentication/logout` | `AuthenticationController` | logout |
| POST | `/v1/api/authentication/payload` | `AuthenticationController` | payload |
| POST | `/v1/api/authentication/current/info` | `AuthenticationController` | currentInfo |
| POST | `/v1/api/authentication/send-temp-mail-code` | `AuthenticationController` | sendTempMailCode |
| POST | `/v1/api/authentication/check-temp-mail-code` | `AuthenticationController` | checkTempMailCode |
| POST | `/v1/api/authentication/update-user-password` | `AuthenticationController` | updateUserPassword |
| POST | `/v1/api/authentication/mfa/reset` | `AuthenticationController` | mfaReset |
| POST | `/v1/api/authentication/log` | `AuthenticationController` | log |
| ANY | `/v1/api/authentication/link-login-auth` | `AuthenticationController` | linkLoginAuth |
| ANY | `/v1/api/authentication/link-login-proxy` | `AuthenticationController` | linkLoginProxy |

#### Security — Authorization
| Method | Path | Controller | Method name |
|--------|------|-----------|-------------|
| POST | `/v1/api/security/authorization/list` | `AuthorizationController` | list |
| POST | `/v1/api/security/authorization/get` | `AuthorizationController` | get |
| POST | `/v1/api/security/authorization/update` | `AuthorizationController` | update |

#### Security — External API Key
| Method | Path | Controller | Method name |
|--------|------|-----------|-------------|
| POST | `/v1/api/security/external-api-key/list` | `ExternalApiKeyController` | list |
| GET | `/v1/api/security/external-api-key/{id}` | `ExternalApiKeyController` | get |
| POST | `/v1/api/security/external-api-key/create` | `ExternalApiKeyController` | create |
| POST | `/v1/api/security/external-api-key/update` | `ExternalApiKeyController` | update |
| POST | `/v1/api/security/external-api-key/delete` | `ExternalApiKeyController` | delete |
| POST | `/v1/api/security/external-api-key/refresh-secret` | `ExternalApiKeyController` | refreshSecret |

#### Security — IP Band
| Method | Path | Controller | Method name |
|--------|------|-----------|-------------|
| POST | `/v1/api/security/ipband/list` | `IpBandController` | list |
| POST | `/v1/api/security/ipband/create` | `IpBandController` | create |
| GET | `/v1/api/security/ipband/{ipBandId}` | `IpBandController` | get |
| POST | `/v1/api/security/ipband/update` | `IpBandController` | update |
| POST | `/v1/api/security/ipband/delete` | `IpBandController` | delete |
| POST | `/v1/api/security/ipband/upload` | `IpBandController` | upload |

#### Setting — Approval
| Method | Path | Controller | Method name |
|--------|------|-----------|-------------|
| POST | `/v1/api/approval/list` | `ApprovalController` | list |
| POST | `/v1/api/approval/download-list` | `ApprovalController` | downloadList |
| GET | `/v1/api/approval/{approvalId}` | `ApprovalController` | get |
| POST | `/v1/api/approval/create` | `ApprovalController` | create |
| POST | `/v1/api/approval/update` | `ApprovalController` | update |
| POST | `/v1/api/approval/delete` | `ApprovalController` | delete |

#### Setting — KPI
| Method | Path | Controller | Method name |
|--------|------|-----------|-------------|
| POST | `/v1/api/kpi/list` | `KpiController` | list |
| POST | `/v1/api/kpi/create` | `KpiController` | create |
| POST | `/v1/api/kpi/update` | `KpiController` | update |
| POST | `/v1/api/kpi/delete` | `KpiController` | delete |
| GET | `/v1/api/kpi/{kpiId}` | `KpiController` | get |

#### Standard Node Label Management
| Method | Path | Controller | Method name |
|--------|------|-----------|-------------|
| POST | `/v1/api/node-label/node-label/list` | `StandardNodeLabelMgmtController` | list |
| POST | `/v1/api/node-label/node-label` | `StandardNodeLabelMgmtController` | get |
| POST | `/v1/api/node-label/node-label-option/list` | `StandardNodeLabelMgmtController` | optionList |
| POST | `/v1/api/node-label/create-node-label` | `StandardNodeLabelMgmtController` | create |
| POST | `/v1/api/node-label/delete-node-label` | `StandardNodeLabelMgmtController` | delete |
| POST | `/v1/api/node-label/update-node-label` | `StandardNodeLabelMgmtController` | update |

#### System Configuration
| Method | Path | Controller | Method name |
|--------|------|-----------|-------------|
| POST | `/v1/api/system/configuration/list` | `SystemConfigurationController` | list |
| POST | `/v1/api/system/configuration/update` | `SystemConfigurationController` | update |
| POST | `/v1/api/system/configuration/create-init` | `SystemConfigurationController` | createInit |
| POST | `/v1/api/system/configuration/apply` | `SystemConfigurationController` | apply |
| POST | `/v1/api/system/configuration/map` | `SystemConfigurationController` | map |
| POST | `/v1/api/system/configuration/get-value` | `SystemConfigurationController` | getValue |

#### Timezone
| Method | Path | Controller | Method name |
|--------|------|-----------|-------------|
| POST | `/v1/api/timezone/list` | `TimeController` | list |

#### User — Group
| Method | Path | Controller | Method name |
|--------|------|-----------|-------------|
| POST | `/v1/api/user/group/list` | `UserGroupController` | list |
| GET | `/v1/api/user/group/{userGroupId}` | `UserGroupController` | get |
| POST | `/v1/api/user/group/create` | `UserGroupController` | create |
| POST | `/v1/api/user/group/update` | `UserGroupController` | update |
| POST | `/v1/api/user/group/delete` | `UserGroupController` | delete |
| POST | `/v1/api/user/group/get-members` | `UserGroupController` | getMembers |
| POST | `/v1/api/user/group/add-members` | `UserGroupController` | addMembers |
| POST | `/v1/api/user/group/remove-members` | `UserGroupController` | removeMembers |

#### User — Info
| Method | Path | Controller | Method name |
|--------|------|-----------|-------------|
| GET | `/v1/api/user/logout` | `UserInfoController` | logout |
| POST | `/v1/api/user/check-password-valid` | `UserInfoController` | checkPasswordValid |
| POST | `/v1/api/user/list` | `UserInfoController` | list |
| POST | `/v1/api/user/create-linked-account` | `UserInfoController` | createLinkedAccount |
| POST | `/v1/api/user/delete-linked-accounts` | `UserInfoController` | deleteLinkedAccounts |
| POST | `/v1/api/user/get-linked-accounts` | `UserInfoController` | getLinkedAccounts |
| POST | `/v1/api/user/upload-template` | `UserInfoController` | uploadTemplate |
| POST | `/v1/api/user/download-template` | `UserInfoController` | downloadTemplate |
| POST | `/v1/api/user/unlock` | `UserInfoController` | unlock |
| POST | `/v1/api/user/create` | `UserInfoController` | create |
| POST | `/v1/api/user/{userId}` | `UserInfoController` | get |
| POST | `/v1/api/user/update` | `UserInfoController` | update |
| POST | `/v1/api/user/delete` | `UserInfoController` | delete |
| POST | `/v1/api/user/update-language` | `UserInfoController` | updateLanguage |
| POST | `/v1/api/user/check-password` | `UserInfoController` | checkPassword |
| POST | `/v1/api/user/update-info` | `UserInfoController` | updateInfo |
| POST | `/v1/api/user/retract` | `UserInfoController` | retract |
| POST | `/v1/api/user/update-password` | `UserInfoController` | updatePassword |
| POST | `/v1/api/user/mfa/reset` | `UserInfoController` | mfaReset |
| POST | `/v1/api/user/reset-password` | `UserInfoController` | resetPassword |

---

### 2.2 Internal API (`/v1/intapi/...`)

| Method | Path | Controller | Method name |
|--------|------|-----------|-------------|
| POST | `/v1/intapi/cluster/node/list` | `ClusterIntController` | nodeList |
| POST | `/v1/intapi/node/nodegroup/list` | `NodeGroupIntController` | list |
| GET | `/v1/intapi/node/nodegroup/project/{projectId}` | `NodeGroupIntController` | getByProject |
| GET | `/v1/intapi/node/nodegroup/affinity/{nodeGroupId}` | `NodeGroupIntController` | getAffinity |
| POST | `/v1/intapi/node/nodegroup/env-id` | `NodeGroupIntController` | getByEnvId |
| GET | `/v1/intapi/node/nodegroup/default/cluster/{clusterId}` | `NodeGroupIntController` | getDefaultByCluster |
| POST | `/v1/intapi/node/nodegroup/update/by-project` | `NodeGroupIntController` | updateByProject |
| POST | `/v1/intapi/authn/token` | `AuthenticationIntController` | token |
| POST | `/v1/intapi/user/{userId}` | `UserInfoIntController` | get |
| POST | `/v1/intapi/user/create` | `UserInfoIntController` | create |
| POST | `/v1/intapi/user/update` | `UserInfoIntController` | update |
| POST | `/v1/intapi/user/delete` | `UserInfoIntController` | delete |

---

## 3. Entity / Table Map

| Entity Class | Table Name | Module |
|-------------|-----------|--------|
| `AnlyEnvMgmt` | `tae_anly_env_mgmt` | analyst/framework |
| `BuiltinImage` | `tae_framework_img_init_mgmt` | analyst/framework |
| `FrameworkInitMgmt` | `tae_framework_init_mgmt` | analyst/framework |
| `AnalysisImage` | `tae_anly_env_img_mgmt` | analyst/image |
| `AnalysisImageCntSlt` | `tae_anly_env_img_cntslt_mgmt` | analyst/image |
| `AnalysisImageOpen` | `tae_anly_env_img_open` | analyst/image |
| `AnalysisImageParam` | `tae_anly_env_img_param` | analyst/image |
| `AnlyEnvMgmtLang` | `tae_anly_env_mgmt_lang` | analyst/multilingual |
| `ProjectEntity` | `tae_dlp_project_mgmt` | analyst/project |
| `ProjectPlatformMappingEntity` | `tae_project_platform_mapping` | analyst/project |
| `Notice` | `tbl_notice_mgmt` | board/notice |
| `NoticeFile` | `tbl_notice_file_list` | board/notice |
| `NoticeLang` | `tbl_notice_mgmt_lang` | board/notice |
| `BusinessSite` | `tai_vjp_factory_mgmt` | business/site |
| `BusinessSiteMember` | `tai_vjp_factory_member_mgmt` | business/site |
| `Cluster` | `tae_cluster_mgmt` | cluster |
| `ClusterProperty` | `tae_cluster_property` | cluster |
| `GatewayListener` | `tae_gateway_listener` | cluster |
| `GatewayMgmt` | `tae_gateway_mgmt` | cluster |
| `InferProxyMgmt` | `tae_infer_proxy_mgmt` | cluster |
| `IngressCtrlMgmt` | `tae_ingress_ctrl_mgmt` | cluster |
| `RouteMgmt` | `tae_route_mgmt` | cluster |
| `SecretMgmt` | `tae_secret_mgmt` | cluster |
| `SecretParam` | `tae_secret_param` | cluster |
| `SecurityPolicyCidr` | `tae_security_policy_cidr` | cluster |
| `SecurityPolicyMgmt` | `tae_security_policy_mgmt` | cluster |
| `VmImage` | `tae_vm_image_mgmt` | cluster |
| `Code` | `tbl_cmn_code` | code |
| `CodeLang` | `tbl_cmn_code_lang` | code |
| `InferAuthKeyIdSequenceEntity` | `tae_infer_auth_key_id_sequence` | common/sequence |
| `NodeGroupIdSequenceEntity` | `tae_node_group_id_sequence` | common/sequence |
| `ConfigmapDataMgmt` | `tae_cmn_configmap_data_mgmt` | configmap |
| `ConfigmapMgmt` | `tae_cmn_configmap_mgmt` | configmap |
| `ProjectVolumeUsage` | `tae_dlp_project_volume_usage` | dashboard |
| `DataVersion` | `tbl_data_version` | dataversion |
| `DbClusterEntity` | `tae_kls_db_cluster` | dbcluster |
| `KlDbClusterPropertyEntity` | `tae_kls_db_cluster_property` | dbcluster |
| `KlVectorStoreImageMgmtEntity` | `tae_kls_vector_store_image_mgmt` | dbcluster |
| `KlVectorStoreListEntity` | `tae_kls_vector_store_list` | dbcluster |
| `Dictionary` | `tbl_dctnr_mgmt` | dictionary |
| `EmbeddingModelParam` | `tae_llm_embedding_model_param_mgmt` | extension |
| `EmbeddingProperty` | `tae_llm_embedding_property` | extension |
| `LLMModelParam` | `tae_llm_model_param_mgmt` | extension |
| `LLMModelProperty` | `tae_llm_model_property` | extension |
| `OcrProperty` | `tae_llm_ocr_property` | extension |
| `ProjectHibernateEntity` | `tae_dlp_project_mgmt` | extension |
| `ProjectMemberMgmtHibernateEntity` | `tae_dlp_project_member_mgmt` | extension |
| `RerankerProperty` | `tae_llm_reranker_property` | extension |
| `ExternalService` | `tae_external_service_mgmt` | externalresource |
| `ExternalServiceCredential` | `tae_external_service_credential_mgmt` | externalresource |
| `ExternalServiceCredentialDetail` | `tae_external_service_credential_detail` | externalresource |
| `ExternalServiceCredentialOpen` | `tae_external_service_credential_open_mgmt` | externalresource |
| `ExternalServiceCredentialScheme` | `tae_external_service_credential_scheme` | externalresource |
| `ExternalServiceMapping` | `tae_external_service_mapping_mgmt` | externalresource |
| `ExternalServiceOpen` | `tae_external_service_open_mgmt` | externalresource |
| `ExternalServiceProvider` | `tae_external_service_provider_mgmt` | externalresource |
| `AnlyEnvImgMgmt` | `tae_anly_env_img_mgmt` | history |
| `DatasetMgmt` | `tae_dataset_mgmt` | history |
| `DatasetUseLog` | `tae_dataset_use_log` | history |
| `OperatingEventMgmt` | `tae_operating_event_mgmt` | history |
| `TrainScheduleGroup` | `tae_train_schedule_grp` | history |
| `TrainScheduleMgmt` | `tae_train_schedule_mgmt` | history |
| `UserAccessLog` | `tbl_user_access_log` | history |
| `UserBatchLog` | `tbl_user_batch_log` | history |
| `UserConnLog` | `tbl_user_conn_log` | history |
| `InferAuthKey` | `tae_infer_auth_key_mgmt` | inference/key |
| `InferAuthKeySvcMapping` | `tae_infer_auth_key_svc_mapping` | inference/key |
| `KlAdvancedParserEntity` | `tae_klp_advanced_parser` | kl/advance |
| `KlSearchPromptEntity` | `tae_kls_llm_prompt_mgmt` | kl/design |
| `KlAuthGroupClctEntity` | `tae_klp_auth_group_collection` | kl/authgroup |
| `KlAuthGroupEntity` | `tae_klp_auth_group` | kl/authgroup |
| `KlAuthGroupProjectEntity` | `tae_klp_auth_group_project` | kl/authgroup |
| `KlAuthGroupTextEntity` | `tae_klp_auth_group_text` | kl/authgroup |
| `KlChunkerInfoMgmtEntity` | `tae_kld_chunker_info_mgmt` | kl/mgmt/chunker |
| `KlClctColumnEntity` | `tae_kls_collection_column` | kl/mgmt |
| `KlClctEntity` | `tae_kls_collection` | kl/mgmt |
| `KlMaskDetailEntity` | `tae_kld_mask_detail` | kl/mgmt/mask |
| `KlMaskExpressionEntity` | `tae_kld_mask_expression` | kl/mgmt/mask |
| `KlMaskMgmtEntity` | `tae_kld_mask_mgmt` | kl/mgmt/mask |
| `KlPipelineMaskEntity` | `tae_kld_pipeline_mask` | kl/mgmt/mask |
| `KlCustomParserExtensionEntity` | `tae_klp_custom_parser_extension` | kl/mgmt/parser |
| `KlParserMgmtEntity` | `tae_klp_parser_mgmt` | kl/mgmt/parser |
| `KlPersonalEntity` | `tae_klp_personal` | kl/personal |
| `KlPiplClctAttrEntity` | `tae_klp_pipeline_collection_attr` | kl/pipeline |
| `KlPiplDataPkgEntity` | `tae_klp_pipeline_data_pkg` | kl/pipeline |
| `KlPiplReindexEntity` | `tae_klp_pipeline_reindex` | kl/pipeline |
| `KlPiplRunEntity` | `tae_klp_pipeline_run` | kl/pipeline |
| `KlPiplScheduleEntity` | `tae_klp_pipeline_schedule` | kl/pipeline |
| `KlpPipelineEntity` | `tae_klp_pipeline` | kl/pipeline |
| `KlVariationMgmtEntity` | `tae_klp_variation_mgmt` | kl/pipeline/variation |
| `KlProjectAnalyzerEntity` | `tae_klp_project_analyzer` | kl/project |
| `KlProjectDetailEntity` | `tae_klp_project_detail` | kl/project |
| `UserConnectionLog` | `tbl_user_conn_log` | log |
| `InferModelMgmtEntity` | `tae_infer_model_mgmt` | manager/inference/multimodel |
| `InferProxyOpenMgmt` | `tae_infer_proxy_open_mgmt` | manager/inference/proxy |
| `InferProxyParam` | `tae_infer_proxy_param` | manager/inference/proxy |
| `InferProxyRuleMgmt` | `tae_infer_proxy_rule_mgmt` | manager/inference/proxy |
| `AnlyEnvImgParam` | `tae_anly_env_img_param` | manager/inference/serving |
| `InferEnvCreateMgmtEntity` | `tae_infer_env_create_mgmt` | manager/inference/serving |
| `InferEnvZoneMgmt` | `tae_infer_env_zone_mgmt` | manager/inference/serving |
| `InferServiceMgmtEntity` | `tae_infer_service_mgmt` | manager/inference/serving |
| `Menu` | `tbl_v3_menu_mgmt` | menu |
| `MenuGroup` | `tbl_v3_menu_group` | menu |
| `MenuGroupMenuList` | `tbl_v3_menu_group_menu_list` | menu |
| `MenuManagementLang` | `tbl_v3_menu_mgmt_lang` | menu |
| `MenuUserAuth` | `tbl_v3_menu_user_auth` | menu |
| `TaeMyMenuMgmt` | `tae_my_menu_mgmt` | mymenu |
| `NodeGroupEntity` | `tae_node_group_mgmt` | node/nodegroup |
| `NodeGroupLabelEntity` | `tae_node_group_label_mgmt` | node/nodegroup |
| `NodeGroupTargetMappingEntity` | `tae_node_group_target_mapping` | node/nodegroup |
| `NotifyMethod` | `tbl_v3_notify_method_mgmt` | notify |
| `NotifyMsg` | `tbl_v3_notify_msg_mgmt` | notify |
| `NotifyTask` | `tbl_v3_notify_task_mgmt` | notify |
| `NotifyMember` | `tbl_notify_member_mgmt` | notify/member |
| `QuartzCronTriggers` | `TBL_QUARTZ_CRON_TRIGGERS` | quartz |
| `QuartzJobDetail` | `TBL_QUARTZ_JOB_DETAILS` | quartz |
| `QuartzSimpleTriggers` | `TBL_QUARTZ_SIMPLE_TRIGGERS` | quartz |
| `QuartzTriggers` | `TBL_QUARTZ_TRIGGERS` | quartz |
| `QuartzJobExecutionHistory` | `TBL_QUARTZ_JOB_EXECUTION_HISTORY` | quartzhistory |
| `QuartzJobHistory` | `TBL_QUARTZ_JOB_HISTORY` | quartzhistory |
| `QuartzTriggerHistory` | `TBL_QUARTZ_TRIGGER_HISTORY` | quartzhistory |
| `InstancePriceEntity` | `tae_instance_price` | resource/instancetype |
| `InstanceType` | `tae_instance_type` | resource/instancetype |
| `InstanceZone` | `tae_instance_zone` | resource/instancetype |
| `ResourceMeteringHist` | `tae_res_metering_hist` | resource/metering |
| `SchedulerAnalyInstanceEnvBilling` | `tbl_scheduler_analy_instance_env_billing` | resource/metering |
| `AnlyEnvConnUrl` | `tae_anly_env_conn_url` | resource/nodeport |
| `EnvNodePort` | `tae_env_nodeport_mgmt` | resource/nodeport |
| `InferEnvNetwork` | `tae_infer_env_network` | resource/nodeport |
| `InferEnvNetworkPort` | `tae_infer_env_network_port` | resource/nodeport |
| `InferServiceEndpointMgmt` | `tae_infer_service_endpoint_mgmt` | resource/nodeport |
| `AnlyEnvCreateMgmt` | `tae_anly_env_create_mgmt` | resource/quota |
| `AnlyEnvCreateParam` | `tae_anly_env_create_param` | resource/quota |
| `DeployMgmt` | `tae_deploy_mgmt` | resource/quota |
| `DlpProjectMgmt` | `tae_dlp_project_mgmt` | resource/quota |
| `DlpProjectQuotaMgmt` | `tae_dlp_project_quota_mgmt` | resource/quota |
| `InferEnvCreateMgmt` | `tae_infer_env_create_mgmt` | resource/quota |
| `InferEnvCreateParam` | `tae_infer_env_create_param` | resource/quota |
| `InferModelMgmt` | `tae_infer_model_mgmt` | resource/quota |
| `InferServiceMgmt` | `tae_infer_service_mgmt` | resource/quota |
| `ModelMgmt` | `tae_model_mgmt` | resource/quota |
| `TrainJobMgmt` | `tae_train_job_mgmt` | resource/quota |
| `TrainRunResult` | `tae_train_run_result` | resource/quota |
| `WorkflowMgmt` | `tae_workflow_mgmt` | resource/quota |
| `ResourceMgmt` | `tae_res_mgmt` | resource/res |
| `SkuMgmt` | `tae_sku_mgmt` | resource/sku |
| `EnvPodState` | `tae_env_pod_state` | resource/state |
| `InstanceInconHist` | `tae_instance_incon_hist` | resource/status |
| `InstanceInconMgmt` | `tae_instance_incon_mgmt` | resource/status |
| `AnalysisMeteringMaxUsage` | `tae_anly_metering_max_usage` | resource/usage |
| `AnlyMeteringUsage` | `tae_anly_metering_usage` | resource/usage |
| `InferFlowMgmt` | `tae_infer_flow_mgmt` | resource/usage |
| `InferMeteringUsage` | `tae_infer_metering_usage` | resource/usage |
| `InferModelDetailMgmt` | `tae_infer_model_detail_mgmt` | resource/usage |
| `ModelHistory` | `tae_model_history` | resource/usage |
| `TrainMeteringUsage` | `tae_train_metering_usage` | resource/usage |
| `ApiKeyMgmt` | `tbl_api_key_mgmt` | security/apikey |
| `Principal` | `tbl_user_mgmt` | security/authentication |
| `AuthorizationMgmt` | `tbl_v3_authorization_mgmt` | security/authorization |
| `ExternalApiKeyMgmt` | `tae_external_api_key_mgmt` | security/externalApiKey |
| `IpBand` | `tbl_ipband_mgmt` | security/ipband |
| `Approval` | `tae_approval_mgmt` | setting/approval |
| `ApprovalCondition` | `tae_approval_condition_mgmt` | setting/approval |
| `ApprovalHis` | `tae_approval_mgmt_hist` | setting/approval |
| `ApprovalReq` | `tae_approval_req_mgmt` | setting/approval |
| `ApprovalReqParam` | `tae_approval_req_param` | setting/approval |
| `Approver` | `tae_approver_mgmt` | setting/approval |
| `ApproverHis` | `tae_approver_mgmt_hist` | setting/approval |
| `Kpi` | `tae_kpi_pool` | setting/kpi |
| `InferenceJobMgmt` | `tae_inference_job_mgmt` | standardnodelabelmgmt |
| `InferenceJobParam` | `tae_inference_job_param` | standardnodelabelmgmt |
| `InferenceWorkflowMgmt` | `tae_inference_workflow_mgmt` | standardnodelabelmgmt |
| `TrainJobCreateParam` | `tae_train_job_create_param` | standardnodelabelmgmt |
| `SystemConfiguration` | `tbl_configuration_mgmt` | system/configuration |
| `TimeMgmt` | `tbl_time_mgmt` | time |
| `UserGroup` | `tbl_user_group` | user/group |
| `UserGroupUserList` | `tbl_user_group_user_list` | user/group |
| `UserAuthHistory` | `tbl_user_auth_history` | user/info |
| `UserInfo` | `tbl_user_mgmt` | user/info |
| `UserLinkedAccount` | `tbl_user_linked_account` | user/info |
| `UserTerms` | `tbl_user_terms` | user/info |
| `UserTermsAgree` | `tbl_user_terms_agree` | user/info |

---

## 4. Quan hệ giữa các module

```
Authentication ──────────── UserInfo (tbl_user_mgmt)
                             └── UserGroup (tbl_user_group)
                             └── UserLinkedAccount

Cluster ─────────────────── NodeGroup (tae_node_group_mgmt)
         │                   └── NodeGroupLabel
         │                   └── NodeGroupTargetMapping
         └── SecretMgmt
         └── GatewayMgmt ── GatewayListener
         └── IngressCtrlMgmt

ResourceQuota ───────────── AnlyEnvCreateMgmt (phân tích env)
                             InferEnvCreateMgmt (inference env)
                             DlpProjectMgmt (project DLP)
                             TrainJobMgmt (train job)

InferAuthKey ────────────── InferAuthKeySvcMapping (mapping với service)

Approval ────────────────── ApprovalReq (yêu cầu phê duyệt)
                             ApprovalCondition
                             Approver / ApproverHis

Menu ────────────────────── MenuGroup ── MenuGroupMenuList
                             MenuUserAuth (phân quyền theo user group)
                             MenuManagementLang (đa ngôn ngữ)

KL (Knowledge Library) ──── KlClctEntity (collection)
                              └── KlClctColumnEntity
                             KlpPipelineEntity (pipeline)
                              └── KlPiplClctAttrEntity, KlPiplRunEntity...
                             KlAuthGroupEntity ── KlAuthGroupClctEntity
                             KlAdvancedParserEntity / KlParserMgmtEntity
                             KlMaskMgmtEntity ── KlMaskDetailEntity

Code ────────────────────── CodeLang (đa ngôn ngữ)
Notice ──────────────────── NoticeFile, NoticeLang
ExternalService ─────────── ExternalServiceCredential ── ExternalServiceCredentialDetail
                             ExternalServiceMapping

QuartzJob ───────────────── QuartzTriggers ── QuartzCronTriggers / QuartzSimpleTriggers
                             QuartzJobHistory / QuartzTriggerHistory

ResourceUsage ───────────── AnlyMeteringUsage / InferMeteringUsage / TrainMeteringUsage
```

---

## 5. Ghi chú kỹ thuật

- **Pattern API**: phần lớn dùng `POST` cho cả read và write (không theo REST thuần), GET chỉ dùng cho detail/list đơn giản.
- **Multilingual**: các module Code, Notice, Menu, Multilingual đều hỗ trợ đa ngôn ngữ qua bảng `*_lang`.
- **Quartz Scheduler**: tích hợp Quartz với history riêng (`TBL_QUARTZ_JOB_HISTORY`, `TBL_QUARTZ_TRIGGER_HISTORY`).
- **KL module**: là module lớn nhất, gồm nhiều sub-domain (collection, pipeline, parser, mask, auth group, personal, project).
- **Internal API** (`/v1/intapi/`): dùng cho giao tiếp nội bộ giữa các service, không expose ra ngoài.
- **External Resource**: quản lý kết nối đến dịch vụ bên ngoài (LLM, embedding, OCR, reranker...).
- **Message lỗi (`err.*`, `msg.*`)**: lưu trong DB bảng `tbl_dctnr_mgmt` (PK `DCTNR_CODE` + `LANG`, text ở `LABLE_NM`), 5 ngôn ngữ `ko/en/ja/de/pl`. Thêm key mới = DML insert đủ 5 dòng, không sửa file `.properties`.
- **Init Data Load framework image** (`FrameworkServiceImpl.initializeFrameworkImage`): catalog ở `tae_framework_img_init_mgmt`, cột `PARAMETER_DATA` (JSON) chứa `paramList` + `connectSolutionList`; mỗi image thiếu trên cluster được tạo qua `AnalysisImageServiceImpl.insertAnalysisImage` (chung validate với API create).
- **Connection Solution / Custom Key** (`tae_anly_env_img_cntslt_mgmt`): `CONNECT_SOLUTION_CD` không nằm trong code `CNTSLT` (`tbl_cmn_code`) → coi là Custom, BE tự set `CUSTOM_YN='Y'` (`validateCustomConnectSolution`). Check trùng code/port ở `insertAnalysisImageConnectSolution`.
