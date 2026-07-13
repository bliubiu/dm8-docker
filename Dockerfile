# ============================================
# 达梦数据库 Docker 镜像构建模板
# ============================================
# 可配置变量（构建时可通过 --build-arg 覆盖）:
#   BASE_IMAGE    = macrosan/kylin:v10-sp3-2403   # 基础镜像
#   DM_USER       = dmdba                          # 达梦运行用户
#   DM_UID        = 53321                          # 用户 UID
#   DM_GID        = 53321                          # 用户 GID
#   DM_INSTALL_DIR = /dmdbms                       # 安装目录
# ============================================

# === 第一阶段：构建环境 ===
FROM macrosan/kylin:v10-sp3-2403 AS builder

# 安装达梦运行所需的依赖和构建工具
RUN yum install -y \
        libaio \
        numactl \
        wget \
        bash \
        curl \
        tar \
        xz \
    && yum clean all \
    && rm -rf /var/cache/yum/*

# 设置工作目录
WORKDIR /install

# 复制达梦安装程序（请将 DMInstall.bin 放在 Dockerfile 同级目录）
COPY DMInstall.bin dm*.key generate_soft_xml.sh /install/

# 创建达梦安装用户和组 (UID/GID 53321 是常见选择)
RUN groupadd -g 53321 -r dinstall && \
    useradd -u 53321 -r -g dinstall -m -d /home/dmdba -s /bin/bash dmdba

# 创建安装需要的目录，并进行静默安装
RUN mkdir -p /dmdbms  && \
    chown -R dmdba:dinstall /dmdbms /install  && \
    chmod +x /install/DMInstall.bin /install/generate_soft_xml.sh

# 确保权限正确
RUN /install/generate_soft_xml.sh && \
    chown -R dmdba:dinstall /install && \
    chmod 644 /install/soft.xml

# 切换到 dmdba 用户进行安装（避免权限问题）
USER dmdba

# 执行静默安装（-q 指定静默安装配置文件）
RUN /install/DMInstall.bin -q /install/soft.xml

# 移动动态库依赖
RUN if [ -d /dmdbms/bin/dependencies ]; then \
        mv /dmdbms/bin/dependencies/* /dmdbms/bin/ 2>/dev/null || true; \
        rmdir /dmdbms/bin/dependencies 2>/dev/null || true; \
    fi

# 清理不必要的文件以减小体积
RUN rm -rf /dmdbms/include \
           /dmdbms/doc \
           /dmdbms/samples \
           /dmdbms/desktop \
           /dmdbms/jdk \
           /dmdbms/uninstall \
           /dmdbms/uninstall.sh \
           /dmdbms/*.txt \
           /dmdbms/bin2 \
           /dmdbms/desktop \
           /dmdbms/drivers \
           /dmdbms/jar \
           /dmdbms/log \
           /dmdbms/script \
           /dmdbms/tool

# === 第二阶段：最终运行镜像 ===
# 使用最精简的 Kylin 镜像
FROM macrosan/kylin:v10-sp3-2403

# 只安装运行时必需的依赖
RUN yum install -y \
        libaio \
        numactl \
        bash \
    && yum clean all \
    && rm -rf /var/cache/yum/*

# 从第一阶段复制已安装的达梦软件（直接指定所有者，避免后续 chown 导致层翻倍）
COPY --from=builder --chown=53321:53321 /dmdbms/bin /dmdbms/bin

# 创建运行时用户和目录
RUN groupadd -g 53321 -r dinstall && \
    useradd -u 53321 -r -g dinstall -m -d /home/dmdba -s /bin/bash dmdba && \
    mkdir -p /dmdata /dmarch /dmslog && \
    chown -R dmdba:dinstall /dmdata /dmarch /dmslog

# 设置环境变量
ENV DM_HOME=/dmdbms/bin \
    PATH=$PATH:/dmdbms/bin \
    LD_LIBRARY_PATH=/dmdbms/bin \
    DATA_DIR=/dmdata \
    ARCH_DIR=/dmarch \
    SLOG_DIR=/dmslog \
    PORT_NUM=5236

# 拷贝启动脚本
COPY --chown=dmdba:dinstall entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

# 切换到 dmdba 用户
USER dmdba

# 设置工作目录
WORKDIR /dmdbms/bin

VOLUME ["/dmdata", "/dmarch", "/dmslog"]

# 添加健康检查
HEALTHCHECK --interval=30s --timeout=3s --retries=3 \
    CMD /dmdbms/bin/disql SYSDBA/${SYSDBA_PWD}@localhost:${PORT_NUM} -e "select 1;" > /dev/null 2>&1 || exit 1

# 用户运行
EXPOSE 5236
ENTRYPOINT ["/entrypoint.sh"]
