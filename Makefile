.PHONY: build clean

# 检查 dm.key 是否有效
CHECK_KEY = $(shell if [ -f dm.key ] && [ $$(stat -c%s dm.key) -eq 648 ]; then echo "exists"; else echo "missing"; fi)

# 生成 soft.xml
soft.xml:
ifeq ($(CHECK_KEY), exists)
	@echo "✅ 找到有效的 dm.key (648 字节)"
	@echo '<?xml version="1.0"?>' > $@
	@echo '<DATABASE>' >> $@
	@echo '  <LANGUAGE>EN</LANGUAGE>' >> $@
	@echo '  <TIME_ZONE>+08:00</TIME_ZONE>' >> $@
	@echo '  <KEY>/install/dm.key</KEY>' >> $@
	@echo '  <INSTALL_TYPE>0</INSTALL_TYPE>' >> $@
	@echo '  <INSTALL_PATH>/dmdbms</INSTALL_PATH>' >> $@
	@echo '  <INIT_DB>N</INIT_DB>' >> $@
	@echo '</DATABASE>' >> $@
else
	@echo "⚠️  未找到有效的 dm.key (需要 648 字节)"
	@echo '<?xml version="1.0"?>' > $@
	@echo '<DATABASE>' >> $@
	@echo '  <LANGUAGE>EN</LANGUAGE>' >> $@
	@echo '  <TIME_ZONE>+08:00</TIME_ZONE>' >> $@
	@echo '  <KEY></KEY>' >> $@
	@echo '  <INSTALL_TYPE>0</INSTALL_TYPE>' >> $@
	@echo '  <INSTALL_PATH>/dmdbms</INSTALL_PATH>' >> $@
	@echo '  <INIT_DB>N</INIT_DB>' >> $@
	@echo '</DATABASE>' >> $@
endif

build: soft.xml
	@echo "========================================="
	@echo "构建达梦数据库镜像..."
	@echo "========================================="
	docker build -t dm8:mini .

clean:
	rm -f soft.xml