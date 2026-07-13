#!/bin/bash
set -e

cleanup() {
    echo "收到停止信号，正在优雅关闭数据库..."
    /dmdbms/bin/dmserver ${DATA_DIR}/DMDB/dm.ini stop 2>/dev/null || true
    exit 0
}

trap cleanup SIGTERM SIGINT

DATA_DIR=${DATA_DIR:-/dmdata}
ARCH_DIR=${ARCH_DIR:-/dmarch}
SLOG_DIR=${SLOG_DIR:-/dmslog}
PORT_NUM=${PORT_NUM:-5236}

SYSDBA_PWD=${SYSDBA_PWD:-SyspwDBA_137}
SYSAUDITOR_PWD=${SYSAUDITOR_PWD:-SyspwDBA_137}
SYSSSO_PWD=${SYSSSO_PWD:-SyspwDBA_137}

EXTENT_SIZE=${EXTENT_SIZE:-32}
PAGE_SIZE=${PAGE_SIZE:-32}
LOG_SIZE=${LOG_SIZE:-512}
ARCH_SPACE_LIMIT=${ARCH_SPACE_LIMIT:-10240}

CHARSET=${CHARSET:-1}
CASE_SENSITIVE=${CASE_SENSITIVE:-0}
BLANK_PAD_MODE=${BLANK_PAD_MODE:-0}
ARCH_FLAG=${ARCH_FLAG:-0}

echo "========================================="
echo "达梦数据库配置:"
echo "  数据目录: ${DATA_DIR}"
echo "  归档目录: ${ARCH_DIR}"
echo "  SQL日志目录: ${SLOG_DIR}"
echo "  端口: ${PORT_NUM}"
echo "  字符集: ${CHARSET} (0:GB18030,1:UTF-8,2:EUC-KR)"
echo "  大小写敏感: ${CASE_SENSITIVE}"
echo "  页大小: ${PAGE_SIZE}KB"
echo "  簇大小: ${EXTENT_SIZE}页"
echo "  归档模式: ${ARCH_FLAG}"
echo "========================================="

mkdir -p ${DATA_DIR} ${ARCH_DIR} ${SLOG_DIR}

if [ ! -d "${DATA_DIR}/DMDB" ]; then
    echo "初始化达梦数据库实例..."
    
    DMINIT_ARGS=(
        "/dmdbms/bin/dminit"
        "PATH=${DATA_DIR}"
        "DB_NAME=DMDB"
        "INSTANCE_NAME=DMDB"
        "PORT_NUM=${PORT_NUM}"
        "SYSDBA_PWD=${SYSDBA_PWD}"
        "SYSAUDITOR_PWD=${SYSAUDITOR_PWD}"
        "EXTENT_SIZE=${EXTENT_SIZE}"
        "PAGE_SIZE=${PAGE_SIZE}"
        "LOG_SIZE=${LOG_SIZE}"
        "CHARSET=${CHARSET}"
        "CASE_SENSITIVE=${CASE_SENSITIVE}"
        "BLANK_PAD_MODE=${BLANK_PAD_MODE}"
        "AUTO_OVERWRITE=1"
        "ARCH_FLAG=${ARCH_FLAG}"
    )
    
    if [ -f /dmdbms/bin/dm.key ]; then
        DMINIT_ARGS+=("SYSSSO_PWD=${SYSSSO_PWD}")
    fi
    
    "${DMINIT_ARGS[@]}"
    echo "达梦数据库实例初始化完成"
    
    if [ "${ARCH_FLAG}" = "1" ]; then
        echo "配置归档日志..."
        mkdir -p ${ARCH_DIR}
        
        cat > ${DATA_DIR}/DMDB/dmarch.ini <<-EOF
[ARCHIVE_LOCAL1]
ARCH_TYPE = LOCAL
ARCH_DEST = ${ARCH_DIR}
ARCH_FILE_SIZE = ${LOG_SIZE}
ARCH_SPACE_LIMIT = ${ARCH_SPACE_LIMIT}
ARCH_FLUSH_BUF_SIZE = 0
EOF
        echo "归档配置完成: ${DATA_DIR}/DMDB/dmarch.ini"
    fi

    echo "配置 SQL 跟踪日志..."
    cat > ${DATA_DIR}/DMDB/sqllog.ini <<-EOF
BUF_TOTAL_SIZE     = 10240
BUF_SIZE           = 1024
BUF_KEEP_CNT       = 6

[SLOG_ALL]
FILE_PATH          = ${SLOG_DIR}
PART_STOR          = 0
SWITCH_MODE        = 2
SWITCH_LIMIT       = 256
ASYNC_FLUSH        = 1
FILE_NUM           = 10
ITEMS              = 0
SQL_TRACE_MASK     = 2:3:7:22:23:24:25:26:27:28:29:31
MIN_EXEC_TIME      = 10
USER_MODE          = 2
USERS              = 
EXECTIME_PREC_FLAG = 0
EOF
    echo "SQL 跟踪日志配置完成: ${DATA_DIR}/DMDB/sqllog.ini"
    
else
    echo "数据库实例已存在，跳过初始化"
fi

if [ ! -f "${DATA_DIR}/DMDB/dm.ini" ]; then
    echo "错误: dm.ini 文件不存在于 ${DATA_DIR}/DMDB/dm.ini"
    echo "请检查数据目录是否正确挂载"
    exit 1
fi

if [ ! -f "/dmdbms/bin/dmserver" ]; then
    echo "错误: dmserver 可执行文件不存在!"
    exit 1
fi

echo "========================================="
echo "启动达梦数据库..."
echo "  数据目录: ${DATA_DIR}"
echo "  端口: ${PORT_NUM}"
echo "========================================="

/dmdbms/bin/dmserver ${DATA_DIR}/DMDB/dm.ini -noconsole &
DM_PID=$!
wait $DM_PID