# builder 阶段 
FROM node:20-alpine AS builder
# 设置工作目录为 /app
WORKDIR /app 

COPY package*.json ./
RUN npm ci
# 复制项目代码到工作目录 排除 
COPY . .
RUN npm run build

# 在Dockerfile中 ,阶段区分是通过FROM 来实现的,每个FROM 都是一个新的阶段
#FROM nginx:stable-alpine #没下载下来,用本地现有的
FROM nginx:stable-alpine3.21-perl

COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=builder /app/dist /usr/share/nginx/html

# 声明server监听的端口为80,但是真正起作用还是nginx.conf中的listen 80; 这行配置 目的是告诉阅读者
EXPOSE 80
# 前台运行 nginx 服务
CMD ["nginx", "-g", "daemon off;"]

#正常 Linux 里，Nginx 常常会自己跑到后台，变成守护进程。
#但 Docker 容器需要有一个前台主进程一直活着，否则容器会退出。
#如果 Nginx 一启动就自己跑后台了，那 Docker 会觉得：
#前台主进程结束了
#容器任务完成了
#容器就停掉了
# 所以需要在 CMD 中添加 -g "daemon off;" 来保持前台主进程一直活着
