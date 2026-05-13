# Vue CI/CD 学习记录-精简版

## 1. 项目目标

这个项目的目标不是做业务，而是完整走一遍前端项目从：

- 初始化
- Docker 容器化
- GitLab CI
- 本地 CD
- 镜像仓库
- Nginx 静态部署

这一整条学习链路。

## 2. 整体流程

### 第 1 步：创建仓库并初始化 Vue 项目

先在 GitLab/JiHuLab 上创建仓库，然后初始化一个 `Vue 3 + Vite + TypeScript` 项目。

核心目标：

- 先把前端项目本地跑起来
- 确认 `npm run dev` 和 `npm run build` 都正常

## 第 2 步：接入 GitLab CI

先写最简单的 `.gitlab-ci.yml`，不要一开始就上复杂构建。

先验证：

- 流水线能不能触发
- Runner 在不在线
- Runner 能不能执行基础命令

核心目标：

- 打通 GitLab 和本地 Runner

## 第 3 步：让 CI 开始构建 Docker 镜像

在 Runner 连通后，把 CI 从“测试任务”升级成“构建任务”，开始执行：

```bash
docker build -t vue-cicd .
```

核心目标：

- 让流水线真正产出可运行镜像

## 第 4 步：编写 Dockerfile，完成前端容器化

先从 Node 单阶段镜像开始，让容器里完成：

1. 安装依赖
2. 执行构建
3. 启动前端页面服务

一开始的运行方式是：

- `Node + vite preview`

也就是容器启动后执行：

```bash
npm run preview
```

核心目标：

- 让前端页面真正能在容器里跑起来

## 第 5 步：解决容器访问问题

为了让浏览器能访问容器里的前端服务，需要处理两件事：

1. 让服务监听容器内正确端口
2. 让服务监听 `0.0.0.0`，而不是只监听 `127.0.0.1`

最终预览命令变成：

```json
"preview": "vite preview --port 80 --host 0.0.0.0"
```

然后通过：

```bash
-p 8080:80
```

把宿主机 `8080` 映射到容器 `80`。

核心目标：

- 浏览器可以通过 `http://localhost:8080` 访问页面

## 第 6 步：把 CI 推进到本地 CD

在已经能构建镜像的基础上，把流水线继续推进成自动部署：

1. 构建镜像
2. 停掉旧容器
3. 删除旧容器
4. 启动新容器

核心部署命令是：

```bash
docker stop vue-cicd-container || true
docker rm vue-cicd-container || true
docker run -d --name vue-cicd-container -p 8080:80 vue-cicd:latest
```

这里一个关键点是：

- `docker run` 必须加 `-d`
- 否则 job 会一直挂着

核心目标：

- 提交到 `main` 后，本地 Runner 自动完成部署

## 第 7 步：手动接通 JiHuLab Container Registry

接下来把本地镜像推广到远程镜像仓库。

手动流程是：

1. 本地 build 镜像
2. `docker login registry.jihulab.com`
3. 给镜像打上远程仓库 tag
4. `docker push`
5. 再 `docker pull`
6. 用 pull 下来的镜像重新运行容器

核心目标：

- 镜像不再只存在本机
- 镜像可以远程保存和拉取

## 第 8 步：理解 Registry 版 CD 脚本

在手动 push / pull 跑通后，开始理解自动化脚本里的几个关键点：

- `CI_REGISTRY`
- `CI_REGISTRY_IMAGE`
- `CI_REGISTRY_USER`
- `CI_REGISTRY_PASSWORD`
- `docker login ... --password-stdin`
- `docker tag`

核心结论：

- GitLab 会自动提供部分 Registry 变量
- `docker tag` 不是重新构建，只是给镜像再起一个名字

## 第 9 步：优化 Docker 构建依赖安装

把 Dockerfile 里的：

```bash
npm install
```

优化为：

```bash
npm ci
```

并改成：

```dockerfile
COPY package*.json ./
RUN npm ci
```

核心目标：

- 让 CI/CD 构建更稳定、更可复现

## 第 10 步：优化 GitLab CI 触发条件

随着文档越来越多，发现只改文档也会触发整套流水线。

所以把触发条件改成：

- 只有关键文件变化时才触发

并通过隐藏模板提取公共规则：

```yaml
.common_rules:
  rules:
    - if: '$CI_COMMIT_BRANCH == "main"'
      changes:
        - src/**/*
        - Dockerfile_nginx
        - nginx.conf
        - package.json
        - package-lock.json
        - .gitlab-ci.yml
```

然后用：

```yaml
extends:
  - .common_rules
```

复用到 `build / push / deploy`。

核心目标：

- 文档更新不再触发流水线

## 第 11 步：从 `vite preview` 迁移到 `Nginx` 静态部署

这是整个项目最后一个关键阶段。

把原来的：

- `Node + vite preview`

迁移成：

- `Node` 只负责 build
- `Nginx` 只负责托管 `dist/`

核心思路是多阶段构建：

第一阶段：

```dockerfile
FROM node:20-alpine AS builder
```

执行：

- `npm ci`
- `npm run build`

第二阶段：

```dockerfile
FROM nginx:stable-alpine3.21-perl
```

执行：

```dockerfile
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=builder /app/dist /usr/share/nginx/html
CMD ["nginx", "-g", "daemon off;"]
```

核心目标：

- 用更接近生产环境的方式托管前端页面

## 第 12 步：配置 Nginx 支持前端路由

为了支持 Vue Router history 模式，增加 `nginx.conf`：

```nginx
server {
    listen 80;
    server_name localhost;
    root /usr/share/nginx/html;
    index index.html;

    location / {
        try_files $uri $uri/ /index.html;
    }

    location /assets/ {
        try_files $uri =404;
    }
}
```

核心作用：

- 静态资源按真实文件返回
- 前端路由刷新时回退到 `index.html`

## 第 13 步：让 CI/CD 适配 Nginx 版本

最后把 `.gitlab-ci.yml` 里的 Docker 文件名提取成变量，例如：

```yaml
variables:
  DOCKER_FILE: Dockerfile_nginx
```

构建命令改成：

```bash
docker build -f $DOCKER_FILE -t vue-cicd .
```

并把：

- `Dockerfile_nginx`
- `nginx.conf`

加入 `rules:changes`。

核心目标：

- 让 Nginx 静态部署版本也能完整接入现有 CI/CD 流程

## 3. 最终结果

到最后，这个项目已经完整跑通了下面这条链路：

1. Vue 项目初始化
2. Docker 容器化
3. GitLab CI
4. 本地 CD
5. JiHuLab Container Registry
6. `npm ci` 构建优化
7. 按文件变化触发流水线
8. Nginx 静态部署

## 4. 一句话总结

这个项目最终完成的是一条从前端初始化，到 Docker、CI、CD、镜像仓库，再到 Nginx 静态部署的完整学习链路，已经足够作为一个比较完整的前端 CI/CD 实践样例。
