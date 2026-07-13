#!/bin/bash
# generate_soft_xml.sh

set -e

# 检查 dm.key 文件
if [ -f "dm.key" ] && [ $(stat -c%s "dm.key") -eq 648 ]; then
    echo "✅ 找到有效的 dm.key (648 字节)"
    LICENSE_KEY="/install/dm.key"
else
    echo "⚠️  未找到有效的 dm.key (需要 648 字节)"
    if [ -f "dm.key" ]; then
        echo "   当前文件大小: $(stat -c%s "dm.key") 字节"
    else
        echo "   dm.key 文件不存在"
    fi
    LICENSE_KEY=""
fi

# 生成 soft.xml
cat > soft.xml <<-EOF
<?xml version="1.0"?>
<DATABASE>
  <LANGUAGE>EN</LANGUAGE>
  <TIME_ZONE>+08:00</TIME_ZONE>
  <KEY>${LICENSE_KEY}</KEY>
  <INSTALL_TYPE>0</INSTALL_TYPE>
  <INSTALL_PATH>/dmdbms</INSTALL_PATH>
  <INIT_DB>N</INIT_DB>
</DATABASE>
EOF

echo "soft.xml 已生成:"
cat soft.xml