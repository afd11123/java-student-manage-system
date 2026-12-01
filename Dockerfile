# ============================================================
#  班级学生成绩管理系统 —— Docker 镜像
#  基线：Tomcat 9（javax.servlet）+ JDK 8，与课程要求一致
#  构建：docker build -t score-management:1.0 .
#  运行：docker run -p 8080:8080 --env-file .env score-management:1.0
# ============================================================
FROM tomcat:9.0-jdk8-temurin

# 作者信息
LABEL maintainer="刘明雄 24110741020"

# 清掉官方镜像自带的示例应用，避免干扰
RUN rm -rf /usr/local/tomcat/webapps/*

# 部署 WAR：文件名决定上下文路径，这里保持 /score-management
COPY target/score-management.war /usr/local/tomcat/webapps/score-management.war

# 时区与字符集：容器默认 UTC 会让数据库时间和页面时间差 8 小时
ENV TZ=Asia/Shanghai \
    LANG=C.UTF-8 \
    JAVA_OPTS="-Dfile.encoding=UTF-8 -Duser.timezone=Asia/Shanghai"

# 应用默认通过环境变量读取数据库配置（见 DBUtil 的环境变量覆盖逻辑）
ENV DB_URL="jdbc:mysql://mysql:3306/score_management?useUnicode=true&characterEncoding=UTF-8&serverTimezone=Asia/Shanghai&useSSL=false&allowPublicKeyRetrieval=true" \
    DB_USERNAME="root" \
    DB_PASSWORD="123456"

# 健康检查：容器内直接访问 /health，数据库不通会返回非 200
HEALTHCHECK --interval=30s --timeout=5s --start-period=40s --retries=3 \
    CMD curl -fsS http://localhost:8080/score-management/health || exit 1

EXPOSE 8080

# 使用官方镜像自带的 catalina.sh run 前台启动，容器不退出
CMD ["catalina.sh", "run"]
