# bulkRNA / GEO 芯片去批次（ComBat + 分位数归一化）专用运行时镜像
#
# 职责单一：在 **bulkrna-base** 上仅增加
#   - Bioconductor **3.20** 的 **preprocessCore**、**sva**
#   - 与 GeoDownload 一致的 **zh_CN.UTF-8**（读中文路径/CSV、Quarto 中文报告更稳）
#
# 不包含：WGCNA、富集栈、GEOquery；PDF 需 XeLaTeX 时请在本层或 base-image 另行叠加 texlive（体积大）。
#
# 构建示例：
#   cd /home/ubuntu/zhaoyiran/TOOL-Dockerfile/bulkRNA/bulkrna-Base && docker build -t quay.io/1733295510/bulkrna-base:V1.0.1 .
#   cd /home/ubuntu/zhaoyiran/TOOL-Dockerfile/bulkRNA/bulkrna-GeoChipBatch && docker build -t quay.io/1733295510/bulkrna-geochipbatch:v1 .

ARG BASE_IMAGE=quay.io/1733295510/bulkrna-base:V1.0.1
FROM ${BASE_IMAGE}

LABEL maintainer="1733295510 <1733295510@qq.com>"
LABEL org.opencontainers.image.title="bulkRNA-GeoChipBatch"
LABEL org.opencontainers.image.description="bulkrna-base + zh_CN.UTF-8 + Bioc 3.20 preprocessCore/sva for GEO chip batch correction."

ENV DEBIAN_FRONTEND=noninteractive
ENV LANG=zh_CN.UTF-8
ENV LC_ALL=zh_CN.UTF-8

ARG R_INSTALL_NCPUS=4
ENV R_INSTALL_NCPUS=${R_INSTALL_NCPUS}

USER root
# 与 GeoDownload 一致：locales + 生成 zh_CN.UTF-8
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
    locales \
 && sed -i '/zh_CN.UTF-8/s/^# //g' /etc/locale.gen \
 && locale-gen zh_CN.UTF-8 \
 && rm -rf /var/lib/apt/lists/*

# bulkrna-base 已含 remotes；与 bulkrna-Bioc / bulkrna-WGCNA 对齐 BiocManager 版本
RUN R -e "nc <- suppressWarnings(as.integer(Sys.getenv('R_INSTALL_NCPUS', '4'))); \
  nc <- if (is.na(nc) || nc < 1L) 1L else nc; \
  options(Ncpus = nc); \
  remotes::install_version('BiocManager', '1.30.27', repos = 'https://cloud.r-project.org', upgrade = 'never')"

RUN R -e "nc <- suppressWarnings(as.integer(Sys.getenv('R_INSTALL_NCPUS', '4'))); \
  nc <- if (is.na(nc) || nc < 1L) 1L else nc; \
  options(Ncpus = nc); \
  repos <- BiocManager::repositories(version = '3.20'); \
  repos['CRAN'] <- 'https://cloud.r-project.org'; \
  options(repos = repos); \
  BiocManager::install(c('preprocessCore', 'sva'), version = '3.20', ask = FALSE, update = FALSE, Ncpus = nc)"

RUN R -e "suppressPackageStartupMessages({ library(preprocessCore); library(sva); }); \
  cat('bulkrna-geochipbatch OK: preprocessCore', as.character(packageVersion('preprocessCore')), \
      ' sva', as.character(packageVersion('sva')), '\n')"

WORKDIR /work
