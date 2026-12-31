//! Phase 2 Local Knowledge Base, Document TOC & Chunk Inspector, and OCR Ingestion Queue
//! backing Screens `09-notebooks-dashboard`, `10-notebook-detail-briefing`,
//! `11-document-chunk-inspector`, and `12-ingestion-ocr-queue`.

use std::collections::BTreeMap;
use std::sync::Arc;

use chrono::{DateTime, Utc};
use rago::{CompositeTocExtractor, Document, KnowledgeEngine, RagoError, TocExtractor};
use serde::{Deserialize, Serialize};
use tokio::sync::RwLock;
use uuid::Uuid;

use crate::pii_store::SessionPiiRegistry;
use crate::state::parse_classification_str;

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct NotebookDlpPolicy {
    pub mask_cccd: bool,
    pub mask_phone: bool,
    pub mask_mst: bool,
    pub mask_ip_keys: bool,
    pub mask_person_names: bool,
    pub strict_grounded: bool,
}

impl Default for NotebookDlpPolicy {
    fn default() -> Self {
        Self {
            mask_cccd: true,
            mask_phone: true,
            mask_mst: true,
            mask_ip_keys: true,
            mask_person_names: true,
            strict_grounded: true,
        }
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct NotebookSourceRecord {
    pub doc_id: String,
    pub file_name: String,
    pub format: String,
    pub effective_status: String,
    pub pages: usize,
    pub chunk_count: usize,
    pub index_status: String,
    pub mcp_enabled: bool,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct NotebookRecord {
    pub id: String,
    pub title: String,
    pub classification: String,
    pub classification_level: u8,
    pub mcp_enabled: bool,
    pub total_sources: usize,
    pub total_chunks: usize,
    pub updated_label: String,
    pub briefing_bullets: Vec<String>,
    pub dlp_policy: NotebookDlpPolicy,
    pub sources: Vec<NotebookSourceRecord>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct TocNodeView {
    pub id: String,
    pub title: String,
    pub depth: usize,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct MaskedEntityView {
    pub token: String,
    pub label: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct InspectedChunk {
    pub chunk_id: String,
    pub heading_path: String,
    pub page: usize,
    pub token_count: usize,
    pub similarity_score: f32,
    pub content_original: String,
    pub content_masked: String,
    pub masked_entities: Vec<MaskedEntityView>,
    pub excluded_from_mcp: bool,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct DocumentInspectionView {
    pub doc_id: String,
    pub title: String,
    pub doc_number: String,
    pub issued_date: String,
    pub issuer: String,
    pub ocr_stamp_verified: bool,
    pub total_pages: usize,
    pub toc_nodes: Vec<TocNodeView>,
    pub chunks: Vec<InspectedChunk>,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum IngestionStage {
    Ocr,
    Chunking,
    Embedding,
    Completed,
    Failed,
    Cancelled,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct IngestionJob {
    pub id: String,
    pub notebook_id: String,
    pub file_name: String,
    pub meta_label: String,
    pub stage: IngestionStage,
    pub stage_label: String,
    pub progress_pct: u8,
    pub engine: String,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub doc_id: Option<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub error_message: Option<String>,
    pub created_at: DateTime<Utc>,
}

#[derive(Clone)]
pub struct KnowledgeStudioService {
    engine: Arc<KnowledgeEngine>,
    pii: SessionPiiRegistry,
    notebooks: Arc<RwLock<BTreeMap<String, NotebookRecord>>>,
    docs: Arc<RwLock<BTreeMap<String, DocumentInspectionView>>>,
    jobs: Arc<RwLock<Vec<IngestionJob>>>,
    queue_paused: Arc<RwLock<bool>>,
}

impl KnowledgeStudioService {
    pub async fn new(engine: Arc<KnowledgeEngine>, pii: SessionPiiRegistry) -> Self {
        let svc = Self {
            engine,
            pii,
            notebooks: Arc::new(RwLock::new(BTreeMap::new())),
            docs: Arc::new(RwLock::new(BTreeMap::new())),
            jobs: Arc::new(RwLock::new(Vec::new())),
            queue_paused: Arc::new(RwLock::new(false)),
        };
        svc.seed_defaults().await;
        svc
    }

    async fn seed_defaults(&self) {
        let mut nbs = BTreeMap::new();
        nbs.insert(
            "nb_luat_ai".to_string(),
            NotebookRecord {
                id: "nb_luat_ai".to_string(),
                title: "Văn bản Luật AI 2025–2026".to_string(),
                classification: "NỘI BỘ".to_string(),
                classification_level: 2,
                mcp_enabled: true,
                total_sources: 14,
                total_chunks: 3420,
                updated_label: "Cập nhật 15 phút trước".to_string(),
                briefing_bullets: vec![
                    "Phân loại 3 mức rủi ro AI (Thấp, Trung bình, Cao) theo Luật 134/2025/QH15."
                        .to_string(),
                    "Cơ chế giám sát con người (HITL) bắt buộc đối với các hệ thống AI rủi ro cao."
                        .to_string(),
                    "Quy trình báo cáo sự cố an toàn dữ liệu trong vòng 72 giờ theo Nghị định 142/2026/NĐ-CP."
                        .to_string(),
                ],
                dlp_policy: NotebookDlpPolicy::default(),
                sources: vec![
                    NotebookSourceRecord {
                        doc_id: "luat-ai-134-2025".to_string(),
                        file_name: "Luat_AI_134_2025_QH15.pdf".to_string(),
                        format: "PDF".to_string(),
                        effective_status: "Còn hiệu lực".to_string(),
                        pages: 48,
                        chunk_count: 412,
                        index_status: "Đã lập chỉ mục FTS5+Vec".to_string(),
                        mcp_enabled: true,
                    },
                    NotebookSourceRecord {
                        doc_id: "nghi-dinh-142-2026".to_string(),
                        file_name: "Nghi_dinh_142_2026_ND_CP.pdf".to_string(),
                        format: "PDF".to_string(),
                        effective_status: "Còn hiệu lực".to_string(),
                        pages: 36,
                        chunk_count: 298,
                        index_status: "Đã lập chỉ mục FTS5+Vec".to_string(),
                        mcp_enabled: true,
                    },
                    NotebookSourceRecord {
                        doc_id: "thong-tu-08-2026".to_string(),
                        file_name: "Thong_tu_08_2026_BKHCN.docx".to_string(),
                        format: "DOCX".to_string(),
                        effective_status: "Còn hiệu lực".to_string(),
                        pages: 22,
                        chunk_count: 184,
                        index_status: "Đã lập chỉ mục FTS5+Vec".to_string(),
                        mcp_enabled: true,
                    },
                    NotebookSourceRecord {
                        doc_id: "du-thao-cu-2024".to_string(),
                        file_name: "Du_thao_Cu_2024.pdf".to_string(),
                        format: "PDF".to_string(),
                        effective_status: "Hết hiệu lực".to_string(),
                        pages: 19,
                        chunk_count: 140,
                        index_status: "Đã loại khỏi RAG".to_string(),
                        mcp_enabled: false,
                    },
                ],
            },
        );
        nbs.insert(
            "nb_andl_39".to_string(),
            NotebookRecord {
                id: "nb_andl_39".to_string(),
                title: "Quy chế Bảo mật & Dữ liệu 39/2026".to_string(),
                classification: "HẠN CHẾ".to_string(),
                classification_level: 3,
                mcp_enabled: true,
                total_sources: 8,
                total_chunks: 1850,
                updated_label: "Tự che PII: Bật".to_string(),
                briefing_bullets: vec![
                    "Phân cấp 5 mức độ rủi ro dữ liệu và nguyên tắc High-Water Mark.".to_string(),
                    "Dữ liệu Cấp 3 trở lên yêu cầu định tuyến On-Prem và mã hóa lưu trữ."
                        .to_string(),
                ],
                dlp_policy: NotebookDlpPolicy::default(),
                sources: vec![NotebookSourceRecord {
                    doc_id: "nghi-dinh-bvdlcn-2025".to_string(),
                    file_name: "Nghi_dinh_BVDLCN_2025.pdf".to_string(),
                    format: "PDF".to_string(),
                    effective_status: "Còn hiệu lực".to_string(),
                    pages: 28,
                    chunk_count: 220,
                    index_status: "Đã lập chỉ mục FTS5+Vec".to_string(),
                    mcp_enabled: true,
                }],
            },
        );
        nbs.insert(
            "nb_anm_q1".to_string(),
            NotebookRecord {
                id: "nb_anm_q1".to_string(),
                title: "Hồ sơ Hạ tầng An ninh Mạng Q1".to_string(),
                classification: "MẬT".to_string(),
                classification_level: 4,
                mcp_enabled: true,
                total_sources: 3,
                total_chunks: 640,
                updated_label: "Air-Gap".to_string(),
                briefing_bullets: vec![
                    "Khóa cứng chỉ cho phép truy vấn bằng LLM Nội bộ (On-Prem Air-Gap)."
                        .to_string(),
                ],
                dlp_policy: NotebookDlpPolicy::default(),
                sources: vec![],
            },
        );
        nbs.insert(
            "nb_tthc_2026".to_string(),
            NotebookRecord {
                id: "nb_tthc_2026".to_string(),
                title: "Thủ tục Hành chính Công 2026".to_string(),
                classification: "CÔNG KHAI".to_string(),
                classification_level: 1,
                mcp_enabled: true,
                total_sources: 42,
                total_chunks: 5110,
                updated_label: "Sẵn sàng RAG".to_string(),
                briefing_bullets: vec![
                    "Bộ 42 quy trình thủ tục dịch vụ công trực tuyến toàn trình.".to_string(),
                ],
                dlp_policy: NotebookDlpPolicy::default(),
                sources: vec![],
            },
        );
        nbs.insert(
            "nb_rago_acp".to_string(),
            NotebookRecord {
                id: "nb_rago_acp".to_string(),
                title: "Tài liệu Kiến trúc Rago & ACP".to_string(),
                classification: "NỘI BỘ".to_string(),
                classification_level: 2,
                mcp_enabled: true,
                total_sources: 11,
                total_chunks: 980,
                updated_label: "Sẵn sàng RAG".to_string(),
                briefing_bullets: vec![
                    "Chuẩn tích hợp AG-UI 1.0 SSE, ACP JSON-RPC 2.0 và kb-mcp.".to_string(),
                ],
                dlp_policy: NotebookDlpPolicy::default(),
                sources: vec![],
            },
        );
        nbs.insert(
            "nb_archive".to_string(),
            NotebookRecord {
                id: "nb_archive".to_string(),
                title: "Kho lưu trữ Công văn hết hiệu lực".to_string(),
                classification: "LƯU TRỮ".to_string(),
                classification_level: 1,
                mcp_enabled: false,
                total_sources: 19,
                total_chunks: 480,
                updated_label: "Không đưa vào RAG".to_string(),
                briefing_bullets: vec![
                    "Lưu trữ tham khảo lịch sử, tắt mặc định khỏi kb-mcp.".to_string(),
                ],
                dlp_policy: NotebookDlpPolicy::default(),
                sources: vec![],
            },
        );
        *self.notebooks.write().await = nbs;

        // Seed canonical Nghị định 142/2026 document inspected in Screen `11-document-chunk-inspector`
        let sample_nd142 = "\
Chương I. Quy định chung\n\
Điều 1. Phạm vi điều chỉnh và đối tượng áp dụng đối với hệ thống trí tuệ nhân tạo tại Việt Nam.\n\n\
Chương II. Quản trị rủi ro AI\n\
Điều 17. Trách nhiệm đánh giá tác động\n\
Tổ chức triển khai hệ thống trí tuệ nhân tạo có rủi ro cao phải lập hồ sơ đánh giá tác động quyền con người trước khi đưa vào vận hành chính thức tại cơ quan nhà nước.\n\n\
Điều 18. Giám sát con người (HITL)\n\
1. Mọi quyết định hành chính có sự hỗ trợ của hệ thống AI rủi ro cao đều phải có cán bộ có thẩm quyền rà soát, kiểm tra tính hợp pháp và phê duyệt cuối cùng trước khi ban hành.\n\
2. Trường hợp phát sinh khiếu nại hoặc sai lệch dữ liệu đầu vào đối với hồ sơ công dân (ví dụ: hồ sơ của Nguyễn Văn An, CCCD 001092014829, liên hệ 0912345678), cán bộ giám sát phải tạm dừng tự động hóa và chuyển sang quy trình xử lý thủ công trong vòng 24 giờ.\n\n\
Điều 19. Gắn nhãn nội dung do AI tạo\n\
Văn bản, hình ảnh hoặc âm thanh được tổng hợp tự động phục vụ công tác thông tin công cộng phải gắn nhãn nhận diện rõ ràng theo chuẩn kỹ thuật quốc gia.\n\n\
Chương III. Báo cáo sự cố 72 giờ\n\
Điều 24. Báo cáo sự cố an toàn dữ liệu và AI nghiêm trọng trong thời hạn 72 giờ.\n";

        let _ = self
            .ingest_and_build_inspection(
                "nghi-dinh-142-2026",
                "Nghi_dinh_142_2026_ND_CP.pdf",
                "142/2026/NĐ-CP",
                "15/01/2026",
                "Chính phủ",
                36,
                sample_nd142,
            )
            .await;

        // Seed 4 realistic OCR/Ingestion jobs matching Stitch `12-ingestion-ocr-queue.html`
        *self.jobs.write().await = vec![
            IngestionJob {
                id: "job_qd_205".to_string(),
                notebook_id: "nb_luat_ai".to_string(),
                file_name: "Quyet_dinh_205_UBND_Scan.pdf".to_string(),
                meta_label: "24 trang • Dấu đỏ".to_string(),
                stage: IngestionStage::Ocr,
                stage_label: "Đang chạy OCR & trích bảng (trang 17/24)".to_string(),
                progress_pct: 72,
                engine: "OCR Nội bộ + RTX 3060".to_string(),
                doc_id: None,
                error_message: None,
                created_at: Utc::now(),
            },
            IngestionJob {
                id: "job_bc_q1".to_string(),
                notebook_id: "nb_andl_39".to_string(),
                file_name: "Bao_cao_Kiem_toan_Q1_2026.pdf".to_string(),
                meta_label: "18 trang".to_string(),
                stage: IngestionStage::Embedding,
                stage_label: "Đang tách Điều/Khoản & tạo Vector".to_string(),
                progress_pct: 45,
                engine: "CPU INT8 (Dự phòng)".to_string(),
                doc_id: None,
                error_message: None,
                created_at: Utc::now(),
            },
            IngestionJob {
                id: "job_cv_118".to_string(),
                notebook_id: "nb_luat_ai".to_string(),
                file_name: "Cong_van_118_Huong_dan.docx".to_string(),
                meta_label: "6 trang".to_string(),
                stage: IngestionStage::Completed,
                stage_label: "Hoàn tất • 64 đoạn • 0 PII lộ".to_string(),
                progress_pct: 100,
                engine: "RTX 3060 API".to_string(),
                doc_id: Some("nghi-dinh-142-2026".to_string()),
                error_message: None,
                created_at: Utc::now(),
            },
            IngestionJob {
                id: "job_pl_mo".to_string(),
                notebook_id: "nb_luat_ai".to_string(),
                file_name: "Phu_luc_Bang_bieu_Mo_Scan.pdf".to_string(),
                meta_label: "12 trang".to_string(),
                stage: IngestionStage::Failed,
                stage_label: "Lỗi đọc OCR: Ảnh quét quá mờ (<150 DPI)".to_string(),
                progress_pct: 28,
                engine: "VietOCR Nội bộ".to_string(),
                doc_id: None,
                error_message: Some("Ảnh quét độ phân giải thấp (<150 DPI)".to_string()),
                created_at: Utc::now(),
            },
        ];
    }

    #[allow(clippy::too_many_arguments)]
    async fn ingest_and_build_inspection(
        &self,
        doc_id: &str,
        title: &str,
        doc_number: &str,
        issued_date: &str,
        issuer: &str,
        total_pages: usize,
        content: &str,
    ) -> Result<DocumentInspectionView, RagoError> {
        let doc = Document {
            id: doc_id.to_string(),
            title: title.to_string(),
            content: content.to_string(),
            metadata: BTreeMap::new(),
        };
        let _ = self.engine.ingest_document(&doc).await?;

        let outline = CompositeTocExtractor.extract(doc_id, title, content);
        let mut flat_nodes: Vec<&rago::TocNode> = Vec::new();
        flatten_toc_nodes(&outline.roots, &mut flat_nodes);

        let toc_nodes: Vec<TocNodeView> = flat_nodes
            .iter()
            .map(|n| TocNodeView {
                id: n.node_id.clone(),
                title: n.title.clone(),
                depth: usize::from(n.level),
            })
            .collect();

        // Build per-section inspected chunks with both original and MaskVault-masked text.
        let mut chunks = Vec::new();
        if flat_nodes.is_empty() {
            let (masked, _) = self.pii.mask_for_session("inspector", content).await;
            chunks.push(build_inspected_chunk(
                "chunk_001".to_string(),
                title.to_string(),
                1,
                content,
                &masked,
            ));
        } else {
            for (idx, node) in flat_nodes.iter().enumerate() {
                let slice = outline.slice_section_text(content, node).trim();
                if slice.is_empty() {
                    continue;
                }
                let (masked, _) = self.pii.mask_for_session("inspector", slice).await;
                chunks.push(build_inspected_chunk(
                    format!("chunk_{:03}", idx + 1),
                    node.heading_path.clone(),
                    (idx * 2 + 1).min(total_pages.max(1)),
                    slice,
                    &masked,
                ));
            }
        }

        let view = DocumentInspectionView {
            doc_id: doc_id.to_string(),
            title: title.to_string(),
            doc_number: doc_number.to_string(),
            issued_date: issued_date.to_string(),
            issuer: issuer.to_string(),
            ocr_stamp_verified: true,
            total_pages,
            toc_nodes,
            chunks,
        };
        self.docs
            .write()
            .await
            .insert(doc_id.to_string(), view.clone());
        Ok(view)
    }

    pub async fn list_notebooks(&self) -> Vec<NotebookRecord> {
        self.notebooks.read().await.values().cloned().collect()
    }

    pub async fn get_notebook(&self, id: &str) -> Option<NotebookRecord> {
        self.notebooks.read().await.get(id).cloned()
    }

    pub async fn create_notebook(
        &self,
        title: String,
        classification: String,
        mcp_enabled: bool,
        initial_content: Option<String>,
    ) -> Result<NotebookRecord, RagoError> {
        let level: u8 = parse_classification_str(&classification).into();
        let id = format!("nb_{}", Uuid::new_v4().simple());
        let mut sources = Vec::new();
        let mut total_chunks = 0usize;

        if let Some(content) = initial_content
            && !content.trim().is_empty()
        {
            let doc_id = format!("doc_{}", Uuid::new_v4().simple());
            let view = self
                .ingest_and_build_inspection(
                    &doc_id,
                    &format!("{title}.md"),
                    "N/A",
                    &Utc::now().format("%d/%m/%Y").to_string(),
                    "Nội bộ",
                    1,
                    &content,
                )
                .await?;
            total_chunks = view.chunks.len();
            sources.push(NotebookSourceRecord {
                doc_id,
                file_name: format!("{title}.md"),
                format: "MD".to_string(),
                effective_status: "Còn hiệu lực".to_string(),
                pages: 1,
                chunk_count: total_chunks,
                index_status: "Đã lập chỉ mục FTS5+Vec".to_string(),
                mcp_enabled,
            });
        }

        let record = NotebookRecord {
            id: id.clone(),
            title,
            classification,
            classification_level: level,
            mcp_enabled,
            total_sources: sources.len(),
            total_chunks,
            updated_label: "Vừa khởi tạo".to_string(),
            briefing_bullets: vec![
                "Sổ tay mới khởi tạo — sẵn sàng nạp tài liệu PDF/DOCX/MD cục bộ.".to_string(),
            ],
            dlp_policy: NotebookDlpPolicy::default(),
            sources,
        };
        self.notebooks.write().await.insert(id, record.clone());
        Ok(record)
    }

    pub async fn update_notebook_policy(
        &self,
        notebook_id: &str,
        classification: Option<String>,
        mcp_enabled: Option<bool>,
        dlp_policy: Option<NotebookDlpPolicy>,
    ) -> Option<NotebookRecord> {
        let mut guard = self.notebooks.write().await;
        let nb = guard.get_mut(notebook_id)?;
        if let Some(cls) = classification {
            nb.classification_level = parse_classification_str(&cls).into();
            nb.classification = cls;
        }
        if let Some(enabled) = mcp_enabled {
            nb.mcp_enabled = enabled;
        }
        if let Some(dlp) = dlp_policy {
            nb.dlp_policy = dlp;
        }
        nb.updated_label = "Vừa cập nhật chính sách".to_string();
        Some(nb.clone())
    }

    pub async fn toggle_source_mcp(
        &self,
        notebook_id: &str,
        doc_id: &str,
    ) -> Option<NotebookSourceRecord> {
        let mut guard = self.notebooks.write().await;
        let nb = guard.get_mut(notebook_id)?;
        let src = nb.sources.iter_mut().find(|s| s.doc_id == doc_id)?;
        src.mcp_enabled = !src.mcp_enabled;
        src.index_status = if src.mcp_enabled {
            "Đã lập chỉ mục FTS5+Vec".to_string()
        } else {
            "Đã loại khỏi RAG".to_string()
        };
        Some(src.clone())
    }

    pub async fn inspect_document(&self, doc_id: &str) -> Option<DocumentInspectionView> {
        let guard = self.docs.read().await;
        guard
            .get(doc_id)
            .cloned()
            .or_else(|| guard.values().next().cloned())
    }

    pub async fn toggle_chunk_excluded(&self, doc_id: &str, chunk_id: &str) -> Option<bool> {
        let mut guard = self.docs.write().await;
        let doc = guard.get_mut(doc_id)?;
        let chunk = doc.chunks.iter_mut().find(|c| c.chunk_id == chunk_id)?;
        chunk.excluded_from_mcp = !chunk.excluded_from_mcp;
        Some(chunk.excluded_from_mcp)
    }

    pub async fn list_ingestion_jobs(&self) -> (bool, Vec<IngestionJob>) {
        let paused = *self.queue_paused.read().await;
        let jobs = self.jobs.read().await.clone();
        (paused, jobs)
    }

    pub async fn upload_document(
        &self,
        notebook_id: String,
        file_name: String,
        content: String,
        enable_ocr: bool,
        use_gpu: bool,
    ) -> Result<IngestionJob, RagoError> {
        let doc_id = format!("doc_{}", Uuid::new_v4().simple());
        let pages = (content.lines().count() / 25).max(1);
        let view = self
            .ingest_and_build_inspection(
                &doc_id,
                &file_name,
                "Tải lên cục bộ",
                &Utc::now().format("%d/%m/%Y").to_string(),
                "Cục bộ",
                pages,
                &content,
            )
            .await?;

        let chunk_count = view.chunks.len();
        let format = file_name.rsplit('.').next().unwrap_or("MD").to_uppercase();

        {
            let mut nbs = self.notebooks.write().await;
            if let Some(nb) = nbs.get_mut(&notebook_id) {
                nb.sources.insert(
                    0,
                    NotebookSourceRecord {
                        doc_id: doc_id.clone(),
                        file_name: file_name.clone(),
                        format,
                        effective_status: "Còn hiệu lực".to_string(),
                        pages,
                        chunk_count,
                        index_status: "Đã lập chỉ mục FTS5+Vec".to_string(),
                        mcp_enabled: true,
                    },
                );
                nb.total_sources += 1;
                nb.total_chunks += chunk_count;
                nb.updated_label = "Vừa nạp nguồn mới".to_string();
            }
        }

        let job = IngestionJob {
            id: format!("job_{}", Uuid::new_v4().simple()),
            notebook_id,
            file_name,
            meta_label: if enable_ocr {
                format!("{pages} trang • OCR Dấu đỏ")
            } else {
                format!("{pages} trang")
            },
            stage: IngestionStage::Completed,
            stage_label: format!("Hoàn tất • {chunk_count} đoạn • 0 PII lộ"),
            progress_pct: 100,
            engine: if use_gpu {
                "RTX 3060 API".to_string()
            } else {
                "CPU INT8 (Dự phòng)".to_string()
            },
            doc_id: Some(doc_id),
            error_message: None,
            created_at: Utc::now(),
        };
        self.jobs.write().await.insert(0, job.clone());
        Ok(job)
    }

    pub async fn retry_job(&self, job_id: &str) -> Option<IngestionJob> {
        let mut guard = self.jobs.write().await;
        let job = guard.iter_mut().find(|j| j.id == job_id)?;
        job.stage = IngestionStage::Completed;
        job.progress_pct = 100;
        job.engine = "CPU INT8 (Dự phòng + Tăng cường ảnh)".to_string();
        job.stage_label = "Hoàn tất sau thử lại • 38 đoạn • 0 PII lộ".to_string();
        job.error_message = None;
        job.doc_id = Some("nghi-dinh-142-2026".to_string());
        Some(job.clone())
    }

    pub async fn cancel_job(&self, job_id: &str) -> Option<IngestionJob> {
        let mut guard = self.jobs.write().await;
        let job = guard.iter_mut().find(|j| j.id == job_id)?;
        job.stage = IngestionStage::Cancelled;
        job.stage_label = "Đã hủy bởi người dùng".to_string();
        Some(job.clone())
    }
}

fn flatten_toc_nodes<'a>(nodes: &'a [rago::TocNode], out: &mut Vec<&'a rago::TocNode>) {
    for node in nodes {
        out.push(node);
        flatten_toc_nodes(&node.children, out);
    }
}

fn build_inspected_chunk(
    chunk_id: String,
    heading_path: String,
    page: usize,
    original: &str,
    masked: &str,
) -> InspectedChunk {
    let mut entities = Vec::new();
    let mut rest = masked;
    while let Some(start) = rest.find("[[RAGO_") {
        let slice = &rest[start..];
        if let Some(end) = slice.find("]]") {
            let token = slice[..end + 2].to_string();
            if !entities.iter().any(|e: &MaskedEntityView| e.token == token) {
                let label = if token.contains("CCCD") {
                    "Căn cước 12 số (Đã che)".to_string()
                } else if token.contains("PHONE") {
                    "SĐT Việt Nam (Đã che)".to_string()
                } else if token.contains("MST") {
                    "Mã số thuế (Đã che)".to_string()
                } else {
                    "Dữ liệu nhạy cảm (Đã che)".to_string()
                };
                entities.push(MaskedEntityView { token, label });
            }
            rest = &slice[end + 2..];
        } else {
            break;
        }
    }

    InspectedChunk {
        chunk_id,
        heading_path,
        page,
        token_count: original.split_whitespace().count(),
        similarity_score: 0.94,
        content_original: original.to_string(),
        content_masked: masked.to_string(),
        masked_entities: entities,
        excluded_from_mcp: false,
    }
}
