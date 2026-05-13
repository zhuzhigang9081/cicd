# Vue CI/CD 学习记录

## 1. 文档目的

这份文档用于记录当前项目从创建到现在的实际演进过程，重点不是业务开发，而是围绕 `Vue + Docker + GitLab CI` 逐步完成 CI/CD 学习实验。

当前时间点是 2026-05-11，仓库当前状态已经可以：

- 本地执行 `npm run build`
- 使用 Docker 构建镜像
- 通过 GitLab CI 在 `main` 分支触发构建任务
- 通过 GitLab CI 自动停止旧容器并启动新容器
- 在本机通过 `http://localhost:8080` 访问最新部署结果
- 手动推送镜像到 JiHuLab Container Registry
- 手动从 JiHuLab Container Registry 拉取镜像并启动容器
- 使用 `Nginx` 托管前端静态文件并完成部署

## 2. 当前项目状态

当前项目的技术栈和工程基础如下：

- 前端框架：`Vue 3`
- 构建工具：`Vite`
- 语言：`TypeScript`
- 状态管理：`Pinia`
- 路由：`Vue Router`
- 容器化：`Docker`
- 持续集成：`GitLab CI`

当前关键文件：

- `package.json`：定义本地开发、构建、预览命令
- `.gitlab-ci.yml`：定义 GitLab CI 流水线
- `Dockerfile` / `Dockerfile_nginx`：定义镜像构建方式
- `nginx.conf`：定义 Nginx 静态资源与前端路由规则
- `.dockerignore`：控制哪些文件不进入镜像构建上下文

## 3. 从 0 到当前的实际步骤

下面按照提交记录，把这次学习过程还原成一条更容易复盘的路径。

### 第 1 步：创建代码仓库

对应提交：

- `e9373f2` `Initial commit`

这一阶段做的事情：

- 在 GitLab/JiHuLab 上创建项目
- 生成默认的仓库说明文件

这一阶段的目标：

- 先拿到一个可以正常提交代码的远程仓库
- 为后续推送前端项目和配置 CI/CD 做准备

### 第 2 步：初始化 Vue 项目

对应提交：

- `a1a0e25` `init`

这一阶段做的事情：

- 使用 `Vue 3 + Vite + TypeScript` 初始化前端项目
- 生成默认目录结构
- 引入 `Pinia` 和 `Vue Router`
- 生成基础配置文件，如：
  - `vite.config.ts`
  - `tsconfig*.json`
  - `src/main.ts`
  - `src/App.vue`
  - `src/views/*`

建议的复现命令可以理解为：

```bash
npm create vue@latest
npm install
npm run dev
```

这一阶段的目标：

- 先确认前端项目能在本地跑起来
- 为后续容器化和 CI 流水线提供最小可运行工程

### 第 3 步：初始化 GitLab CI

对应提交：

- `dd801a4` `init gitlab ci`

这一阶段做的事情：

- 新增 `.gitlab-ci.yml`
- 定义最初的测试流水线
- 任务内容以验证 Runner 连通性为主，比如：
  - 输出当前目录
  - 查看环境变量
  - 输出 `docker --version`

最初的核心思路不是“直接构建成功”，而是先确认：

- GitLab 能否成功触发流水线
- Runner 是否在线
- Runner 上是否具备基础执行环境

这是 CI 学习里很重要的一步，因为很多问题其实先出在 Runner 连通性，而不是脚本本身。

### 第 4 步：测试 CI 是否能连接到本地 Runner

对应提交：

- `0c0885c` `test`
- `2e53941` `fix :ci 链接本地mac runner`

这一阶段做的事情：

- 通过修改项目内容触发流水线
- 在 `.gitlab-ci.yml` 中增加 Runner 标签
- 让任务明确落到本地 `mac` Runner 上执行

这一阶段的目标：

- 验证代码提交后，GitLab 能把任务分配到你自己的 Runner
- 解决“流水线挂起 / 找不到可用执行器”的问题

### 第 5 步：把 CI 从测试任务切到构建任务

对应提交：

- `4559e3f` `docker 打包`
- `26550b9` `fix`
- `803415b` `fix`

这一阶段做的事情：

- `.gitlab-ci.yml` 从最初的 `test` 阶段切换为 `build` 阶段
- 任务脚本开始执行 `docker build -t vue-cicd .`
- 在流水线中打印镜像列表，并用 `grep vue-cicd` 验证镜像是否存在
- 通过 `only: main` 限制只有 `main` 分支触发该构建流程

这一阶段的目标：

- 不再只是验证 Runner 在线
- 开始让 CI 真正做“可交付物构建”

这一步可以理解成：CI 从“联通性测试”升级到“构建验证”。

### 第 6 步：补上 Dockerfile，开始容器化前端项目

对应提交：

- `970c7b4` `添加 dockerfile`

这一阶段做的事情：

- 新增 `Dockerfile`
- 新增 `.dockerignore`
- 使用 `node` 镜像作为构建基础环境
- 在容器里执行：
  - 复制 `package.json`
  - 安装依赖
  - 复制项目代码
  - 执行项目命令

这是整个学习过程中的关键节点，因为从这里开始：

- CI 不只是跑一段脚本
- 而是开始构建标准化运行环境

也就是说，项目开始具备“环境可复制”的能力。

### 第 7 步：围绕 Node 版本和镜像细节反复调试

对应提交：

- `916f8bb` `修改node 为18`
- `6b29187` `修改node22`
- `955ad46` `fix`
- `4d315a5` `fix`

这一阶段做的事情：

- 在 `Dockerfile` 中尝试不同的 Node 基础镜像版本
- 根据构建情况调整镜像选择
- 逐步回到能稳定满足当前项目依赖要求的配置

为什么会出现这一步：

- 前端脚手架、Vite、TypeScript 以及依赖版本，对 Node 版本是有要求的
- 镜像版本不匹配时，常见问题包括：
  - 安装依赖失败
  - 构建命令失败
  - 某些 CLI 行为不一致

这个阶段的意义是：

- 你已经开始接触 CI/CD 里非常真实的一类问题
- 同一份代码，本地能跑，不代表容器里一定能跑

### 第 8 步：持续调整 Docker 中执行的命令

对应提交：

- `c45fb7a` `修改打包命令`
- `dc57e49` `切换预览脚本`
- `fb67a00` `fix`
- `b210d99` `fix`
- `b1f9790` `fix:监听所以网络接口`

这一阶段做的事情：

- 在 `Dockerfile` 中调整启动命令和构建命令
- 在 `package.json` 中调整 `preview` 脚本
- 让预览服务监听外部网络接口，而不是只监听容器内部默认地址
- 为容器访问补上端口和 `host` 参数

这一阶段非常典型，说明你已经从“把镜像构建出来”进入到“让容器内服务真正可访问”的阶段。

当前 `preview` 命令已经是：

```bash
npm run preview
```

对应脚本：

```json
"preview": "vite preview --port 80 --host 0.0.0.0"
```

这一步的意义：

- 解决容器内服务只能本机访问的问题
- 让浏览器或外部机器可以访问容器中的前端服务

### 第 9 步：在 Docker 构建阶段真正执行前端打包

当前 `Dockerfile` 的思路已经变成：

1. 基于 `node:20-alpine`
2. 复制 `package.json`
3. 安装依赖
4. 复制全部代码
5. 执行 `npm run build`
6. 暴露 `80` 端口
7. 用 `npm run preview` 启动

这说明你已经把镜像构建流程从“仅运行命令”推进成“先产出构建结果，再提供预览服务”。

这一阶段对应的价值是：

- 可以验证项目在容器里是否真的能完成生产构建
- 可以为下一步部署打基础

### 第 10 步：通过提交反复验证流水线

对应提交：

- `cf68566` `再次测试`
- `060b882` `fix`
- `ae02825` `fix`

这一阶段做的事情：

- 通过一些小改动反复触发流水线
- 用最小修改验证 CI 配置是否稳定

这是非常合理的练习方式，因为在搭 CI/CD 时：

- 先保证“每次提交都能稳定触发”
- 再去优化部署流程

### 第 11 步：给阶段性结果打标签

对应标签：

- `v0.1.0`
- `v1.0.0`

这一阶段做的事情：

- 给关键节点打版本标签

这说明你的学习过程已经开始具备“里程碑意识”：

- `v0.1.0` 可以理解为 CI/Docker 初步跑通
- `v1.0.0` 可以理解为当前这一轮构建验证阶段告一段落

### 第 12 步：把 CI 推进为本地 CD 自动部署

这一阶段做的事情：

- 保持 Runner 仍然运行在本地 Mac 上
- 在 `.gitlab-ci.yml` 中新增 `deploy` 阶段
- 让流水线在镜像构建完成后自动执行本地部署
- 部署脚本按顺序完成：
  - 停止旧容器
  - 删除旧容器
  - 启动新容器
- 将容器端口 `80` 映射到宿主机 `8080`

当前流水线的核心思路已经变成：

1. `build` 阶段执行 `docker build -t vue-cicd .`
2. `deploy` 阶段执行：

```bash
docker stop vue-cicd-container || true
docker rm vue-cicd-container || true
docker run -d --name vue-cicd-container -p 8080:80 vue-cicd:latest
```

这一阶段的目标：

- 不只是“构建成功”
- 而是让每次推送到 `main` 后，都自动把本地运行中的前端容器更新成最新版本

这一阶段踩到的一个关键点是：

- `docker run` 必须加 `-d`

原因是：

- 你的镜像启动后会执行 `vite preview`
- 如果不加 `-d`，容器会以前台方式运行
- GitLab job 会一直挂着，后续命令无法正常结束

所以这一步的经验可以总结为：

- `CI` 负责把镜像构建出来
- `CD` 负责把旧容器替换成新容器，并让页面可访问

到这一步，你已经完成了一个最小可用的本地 CD 闭环：

1. 提交代码到 `main`
2. GitLab CI 自动触发
3. 本地 Runner 构建新镜像
4. 本地 Runner 停掉旧容器并启动新容器
5. 浏览器访问 `http://localhost:8080` 查看最新结果

### 第 13 步：手动接通 JiHuLab Container Registry

这一阶段做的事情：

- 在 JiHuLab 项目中开启并使用 Container Registry
- 本地手动登录 `registry.jihulab.com`
- 将本地构建好的镜像重新打成 Registry 完整路径
- 手动将镜像 push 到 JiHuLab
- 再从 JiHuLab 手动 pull 镜像回来
- 使用 pull 下来的远程镜像重新运行容器

这一阶段的核心意义是：

- 镜像不再只存在本地 Docker 环境里
- 镜像开始具备“远程保存、远程拉取、跨机器复用”的能力

你这一阶段实际跑通的链路可以理解为：

1. 本地构建镜像

```bash
DOCKER_BUILDKIT=0 docker build -t vue-cicd .
```

### 备注,这块的内容在git仓库中的容器仓库中有提示

2. 登录 JiHuLab Registry

```bash
docker login registry.jihulab.com
```

3. 将本地镜像重新打 tag 为 Registry 路径

```bash
docker tag vue-cicd:latest registry.jihulab.com/<namespace>/<image>:latest
```

4. 手动推送镜像

```bash
docker push registry.jihulab.com/<namespace>/<image>:latest
```

5. 手动拉取镜像

```bash
docker pull registry.jihulab.com/<namespace>/<image>:latest
```

6. 用远程镜像启动容器

```bash
docker stop vue-cicd-container || true
docker rm vue-cicd-container || true
docker run -d --name vue-cicd-container -p 8080:80 registry.jihulab.com/<namespace>/<image>:latest
```

这一阶段也踩到了两个很典型的点：

1. `push access denied` 或 `insufficient_scope`
   - 通常意味着没有正确登录 Registry，或者登录凭证没有 `write_registry` 权限

2. 本地镜像 tag 路径和 JiHuLab 项目真实 Registry 路径不一致
   - 必须以 JiHuLab 页面里显示的真实镜像地址为准
   - 不能只看本地镜像名随便 push

这一阶段的经验可以总结为：

- 本地 `docker build` 只能得到“本机镜像”
- 只有完成 `tag + push`，镜像才真正进入远程仓库
- 只有完成 `pull + run`，才能证明远程仓库里的镜像确实可部署

到这一步，你已经从“本地单机容器化部署”进一步走到了“接通镜像仓库”的阶段。

### 第 14 步：理解基于 Registry 的 CD 脚本写法

当镜像仓库手动链路跑通后，下一步就开始理解“如何把这些命令写进 `.gitlab-ci.yml`”。

这一阶段重点不是立刻改文件，而是先把几个关键概念理解清楚：

- GitLab 里的 Registry 变量从哪里来
- `docker login` 为什么这样写
- `--password-stdin` 是什么意思
- `docker tag` 是不是必须
- `build` 时直接打远程 tag 和后续再 `tag` 有什么区别

#### 14.1 常见 Registry 变量从哪里来

在 GitLab CI/CD 里，像下面这些变量很多都不是手工定义的，而是 GitLab 在 job 运行时自动注入的预定义变量：

- `CI_REGISTRY`
- `CI_REGISTRY_IMAGE`
- `CI_REGISTRY_USER`
- `CI_REGISTRY_PASSWORD`

可以这样理解：

- `CI_REGISTRY`：镜像仓库地址
- `CI_REGISTRY_IMAGE`：当前项目对应的镜像仓库路径
- `CI_REGISTRY_USER`：CI 登录镜像仓库时的用户名
- `CI_REGISTRY_PASSWORD`：CI 登录镜像仓库时的密码

这一阶段学到的关键点是：

- 不是所有变量都要去 `Settings > CI/CD > Variables` 里手动建
- 以 `CI_` 开头的很多变量，本身就是 GitLab 自动提供的

#### 14.2 `docker login` 这句命令是什么意思

CD 脚本中常见的一句是：

```bash
echo "$CI_REGISTRY_PASSWORD" | docker login $CI_REGISTRY -u $CI_REGISTRY_USER --password-stdin
```

这句命令可以拆成三部分理解：

1. `echo "$CI_REGISTRY_PASSWORD"`
   - 取出 GitLab CI 自动提供的镜像仓库密码

2. `|`
   - 管道符，把前面的输出传给后面的命令

3. `docker login $CI_REGISTRY -u $CI_REGISTRY_USER --password-stdin`
   - 用给定用户名登录镜像仓库，并且从标准输入读取密码

用一句更口语化的话说，就是：

- 用 GitLab 自动给我的账号和密码，自动登录 JiHuLab 的镜像仓库

#### 14.3 `--password-stdin` 是什么意思

这一阶段还专门理解了：

```bash
--password-stdin
```

它的意思是：

- 不把密码直接写在命令参数里
- 而是从标准输入里读取密码

这样做的好处是：

- 更安全
- 不容易把密码直接暴露在命令历史里
- 也更适合写在 CI 脚本中

所以可以把它记成一句话：

- 密码不是手打在命令里，而是“喂”给 `docker login`

#### 14.4 为什么有时候要 `docker tag`

在 Registry 版本的 CD 脚本里，常见会看到：

```bash
docker build -t vue-cicd:latest .
docker tag vue-cicd:latest $CI_REGISTRY_IMAGE:latest
docker push $CI_REGISTRY_IMAGE:latest
```

这一阶段理解到的重点是：

- `docker tag` 不是重新构建镜像
- 它只是给同一个镜像再起一个名字

也就是说：

- `vue-cicd:latest` 是一个名字
- `$CI_REGISTRY_IMAGE:latest` 也是一个名字
- 这两个名字可以指向同一个镜像

所以 `docker tag` 更像是：

- 给现有镜像创建一个“发布用别名”

#### 14.5 `docker tag` 不是必须的

如果你一开始构建镜像时，就直接用远程仓库路径打 tag：

```bash
docker build -t $CI_REGISTRY_IMAGE:latest .
```

那么后面完全可以直接：

```bash
docker push $CI_REGISTRY_IMAGE:latest
```

这种情况下，就不一定还需要额外的：

```bash
docker tag vue-cicd:latest $CI_REGISTRY_IMAGE:latest
```

所以这一步的理解是：

- `docker tag` 不是必须动作
- 它只是在“先用本地名 build，再换成远程名 push”的写法里比较常见

#### 14.6 两种写法的区别

这一阶段最终把 Registry 版本的脚本理解成两种思路：

第一种：先 build 本地名，再 tag 成远程名

```bash
docker build -t vue-cicd:latest .
docker tag vue-cicd:latest $CI_REGISTRY_IMAGE:latest
docker push $CI_REGISTRY_IMAGE:latest
```

第二种：build 时直接打远程 tag

```bash
docker build -t $CI_REGISTRY_IMAGE:latest .
docker push $CI_REGISTRY_IMAGE:latest
```

第一种更适合教学和本地调试，因为：

- 本地镜像名更直观
- 更容易区分“本地镜像”和“发布镜像”

第二种更简洁，因为：

- 少一步 `docker tag`
- 逻辑更直接

这一阶段的收获是：

- 自己已经不只是“会照着命令抄”
- 而是开始理解每一条 Registry/CD 命令为什么这么写

### 第 15 步：把 Docker 依赖安装优化成 `npm ci`

在前面的镜像构建流程里，最初使用的是：

```bash
npm install
```

后面做了一次针对 CI/CD 场景的优化，把它改成了：

```bash
npm ci
```

同时，`Dockerfile` 中也配合改成先复制锁文件再安装依赖：

```dockerfile
COPY package*.json ./
RUN npm ci
```

这一阶段的核心理解是：

- `npm install` 更偏向日常本地开发
- `npm ci` 更偏向 CI/CD、Docker、自动化构建环境

之所以在这里更推荐 `npm ci`，主要有几个原因：

1. 它会严格按照 `package-lock.json` 安装依赖
2. 构建结果更稳定、更可复现
3. 更适合自动化环境
4. 一般也会比 `npm install` 更干净

这一阶段的经验可以总结为：

- 本地开发可以继续使用 `npm install`
- 进入 Docker 构建和 CI/CD 环境后，优先考虑 `npm ci`

这一步虽然不改变整体发布流程，但它提高了镜像构建过程的一致性，也让 CI/CD 这条链路更贴近正式工程实践。

### 第 16 步：提取公共 `rules`，让文档提交不再触发 CI/CD

随着学习记录文档不断更新，出现了一个很实际的问题：

- 只是修改 `CI-CD学习记录.md` 这样的文档文件
- 也会触发整套 CI/CD 流水线

这会带来两个明显问题：

1. 流水线资源被浪费
2. 文档更新和真正的构建部署混在一起，不够清晰

所以这一阶段做了一个触发条件上的优化：

- 不再只用 `main` 分支作为触发条件
- 改成“只有关键文件变化时才触发”

这一步的核心做法是：

1. 把公共触发规则提取成隐藏模板
2. 通过 `extends` 让 `build / push / deploy` 三个 job 复用同一套规则

示意结构类似：

```yaml
.common_rules:
  rules:
    - if: '$CI_COMMIT_BRANCH == "main"'
      changes:
        - src/**/*
        - public/**/*
        - Dockerfile
        - .dockerignore
        - package.json
        - package-lock.json
        - .gitlab-ci.yml
        - index.html
        - vite.config.ts
        - tsconfig.json
        - tsconfig.app.json
        - tsconfig.node.json
```

然后在每个 job 中通过：

```yaml
extends:
  - .common_rules
```

来复用这套规则。

这一阶段的效果是：

- 修改源码、配置文件、Docker 相关文件时，流水线照常触发
- 只修改文档类文件时，不再触发构建、推送、部署

这一阶段还顺手明确了一个配置经验：

- `rules` 和 `only` 不建议混用

因为两者都在控制 job 是否触发，如果同时存在：

- 配置意图会变得不够清晰
- 后续维护时也更容易混淆

所以这一步最终的处理思路是：

- 使用 `rules` 统一管理触发条件
- 不再继续依赖 `only`

这一步虽然没有改变部署结果本身，但它明显提升了 CI/CD 流水线的使用体验，也让这份学习项目开始具备“按变更内容触发”的意识。

### 第 17 步：从 `vite preview` 迁移到 `Nginx` 静态部署

这是这个项目里比较重要的一个收官阶段。

在前面的实现里，项目虽然已经可以通过 Docker 和 CI/CD 跑起来，但容器内部真正提供页面的是：

```bash
npm run preview
```

也就是：

- 基于 `Node`
- 启动 `vite preview`
- 用 Vite 的预览服务对外提供页面

这一阶段最终把运行方式升级成了更标准的前端静态部署方案：

- `Node` 只负责构建
- `Nginx` 只负责运行
- 真正对外提供页面的是 `Nginx`

#### 17.1 迁移前后的核心区别

迁移前：

- 容器基础镜像是 `node`
- 构建和运行都在同一个 Node 容器里完成
- 容器启动后执行的是 `vite preview`

迁移后：

- 第一阶段使用 `node` 构建 `dist/`
- 第二阶段使用 `nginx` 托管静态文件
- 容器启动后执行的是 `nginx`

这一阶段最核心的理解是：

- 以前部署的是“一个能运行 Vite 预览服务的 Node 容器”
- 现在部署的是“一个提供 `dist/` 静态文件的 Nginx 容器”

#### 17.2 Dockerfile 的结构变化

迁移后的 Dockerfile 思路变成了多阶段构建：

第一阶段：

```dockerfile
FROM node:20-alpine AS builder
WORKDIR /app
COPY package*.json ./
RUN npm ci
COPY . .
RUN npm run build
```

这一步的作用是：

- 把源码复制进容器
- 安装依赖
- 执行构建
- 产出 `/app/dist`

第二阶段：

```dockerfile
FROM nginx:stable-alpine3.21-perl
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=builder /app/dist /usr/share/nginx/html
EXPOSE 80
CMD ["nginx", "-g", "daemon off;"]
```

这一步的作用是：

- 使用 `nginx` 作为最终运行环境
- 把前面 builder 阶段生成的 `dist` 复制进 Nginx 静态目录
- 启动 Nginx 前台服务

#### 17.3 为什么要用 `COPY --from=builder`

这一阶段还重点理解了：

```dockerfile
COPY --from=builder /app/dist /usr/share/nginx/html
```

它的意思不是从宿主机复制，而是：

- 从前一个名为 `builder` 的 Docker 构建阶段里
- 把 `/app/dist` 拿过来
- 放到当前 Nginx 容器里

这样做的意义是：

- 不依赖宿主机本地是否提前执行过 `npm run build`
- 构建过程更闭环
- Docker/CI/CD 环境更稳定

#### 17.4 Nginx 配置的作用

这一步还新增了 `nginx.conf`，核心配置大致是：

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

这份配置的主要作用是：

1. 让 Nginx 监听 `80` 端口
2. 从 `/usr/share/nginx/html` 提供静态文件
3. 支持 Vue Router 的前端路由刷新
4. 对 `/assets/` 这类静态资源严格返回真实文件

其中最重要的一句是：

```nginx
try_files $uri $uri/ /index.html;
```

它的意义是：

- 先找真实文件
- 再找目录
- 如果都找不到，就回退到 `index.html`

这正是单页应用在 history 路由模式下避免刷新 404 的关键。

#### 17.5 `EXPOSE 80` 和 `listen 80` 的理解

这一阶段还进一步把几个端口概念理顺了：

- `listen 80;`
  - 决定真正监听端口的是 Nginx 本身

- `EXPOSE 80`
  - 只是镜像层面的声明，告诉阅读者和工具“这个镜像主要对外使用 80 端口”

- `docker run -p 8080:80`
  - 决定宿主机端口如何映射到容器端口

也就是说，真正起作用的是：

1. Nginx 自己监听 `80`
2. Docker 把宿主机 `8080` 转发到容器 `80`

#### 17.6 为什么 Header 里会出现 `Server: nginx/...`

迁移完成后，在浏览器开发者工具里可以明显看到：

- 响应头里出现了 `Server: nginx/...`

这一步也帮助区分了两种方案：

- 以前是 `vite preview` 在响应请求
- 现在是 `nginx` 在响应请求

所以它不是“有没有容器化”的区别，而是：

- 容器里到底是谁在处理 HTTP 请求

#### 17.7 CI/CD 配置如何配合迁移

这一阶段中，`.gitlab-ci.yml` 的主流程并没有被推翻，仍然保留：

- `build`
- `push`
- `deploy`

变化主要有两点：

1. 将新的 Docker 文件名提取成变量，例如：

```yaml
variables:
  DOCKER_FILE: Dockerfile_nginx
```

2. 构建命令改为：

```bash
docker build -f $DOCKER_FILE -t vue-cicd .
```

同时，触发规则中也把：

- `Dockerfile_nginx`
- `nginx.conf`

纳入了 `changes` 范围，确保这些部署关键文件变化时，流水线能自动触发。

#### 17.8 这一阶段的最终收获

完成这一步后，这个项目就不只是学会了“让前端页面在容器里跑起来”，而是进一步理解了：

- 前端项目为什么常用 `Nginx` 做静态部署
- `Node` 和 `Nginx` 在部署链路里的职责区别
- 多阶段 Docker 构建到底解决了什么问题
- 为什么生产环境更倾向于托管 `dist/`，而不是长期运行 `vite preview`

这一阶段可以看作整个学习项目的最终收官版本，因为到这里为止，你已经把：

- 本地构建
- Docker 容器化
- GitLab CI
- 本地 CD
- JiHuLab 镜像仓库
- 触发优化
- Nginx 静态部署

这一整条链路都完整跑通了。

## 4. 到目前为止，你实际上完成了什么

如果把上面的过程压缩成一句话，那么当前项目已经完成了下面几件核心事情：

1. 创建了一个可运行的 Vue 3 工程
2. 把代码托管到 GitLab
3. 配置了 GitLab CI 流水线
4. 让流水线成功连接到本地 Mac Runner
5. 让流水线可以执行 Docker 构建
6. 为项目编写了 Dockerfile
7. 解决了 Node 版本、构建命令、预览命令、监听地址等常见问题
8. 让容器镜像可以真正运行起来，并通过端口映射访问页面
9. 完成了基于本地 Runner 的自动部署闭环
10. 手动打通了 JiHuLab Container Registry 的推送和拉取链路
11. 理解了基于 Registry 的 CD 脚本中变量、登录、打 tag 的核心原理
12. 将 Docker 构建中的依赖安装优化为更适合 CI/CD 的 `npm ci`
13. 通过提取公共 `rules`，实现了“文档更新不触发流水线”的触发优化
14. 将运行方案从 `vite preview` 升级为更贴近生产环境的 `Nginx` 静态部署

## 5. 如果重新从头做一遍，建议按这个顺序

如果以后你想重新练一次，建议按下面顺序操作。

### 阶段 A：先把前端项目跑起来

1. 创建 GitLab 项目
2. 初始化 `Vue 3 + Vite + TypeScript` 工程
3. 本地执行：

```bash
npm install
npm run dev
npm run build
```

4. 确认本地开发和打包没问题后再提交到仓库

### 阶段 B：先打通 CI，不要一开始就上复杂部署

1. 新建 `.gitlab-ci.yml`
2. 先写最简单的测试任务：
   - `pwd`
   - `whoami`
   - `docker --version`
3. 配置并绑定 Runner 标签
4. 提交代码，验证流水线是否成功执行

## 6. 本地 Mac Runner 创建与启动步骤

这一节专门记录“如何在自己的 Mac 上创建 GitLab Runner”，后面如果你重装电脑、换项目，或者 Runner 丢了，都可以直接照着做。

### 6.1 先理解 Runner 是什么

在你的这个项目里，Runner 的作用可以简单理解为：

- GitLab 负责下发任务
- 你本地的 Runner 负责真正执行任务
- 当前你使用的是 `shell` 执行器

也就是说，流水线里的命令实际上是在你自己的 Mac 终端环境里执行的。

### 6.2 准备工作

开始前，建议先确认下面几件事：

1. 你已经有一个 GitLab/JiHuLab 项目
2. 你有权限进入项目的 `Settings > CI/CD > Runners`
3. 你的电脑已经安装好：
   - `git`
   - `docker`
   - `gitlab-runner`

可以先在终端检查：

```bash
git --version
docker --version
gitlab-runner --version
```

### 6.3 安装 gitlab-runner

如果你的 Mac 还没有安装 `gitlab-runner`，常见方式是使用 Homebrew：

```bash
brew install gitlab-runner
```

安装完成后可以确认路径：

```bash
which gitlab-runner
```

在你的当前环境里，命令路径就是：

```bash
/opt/homebrew/bin/gitlab-runner
```

### 6.4 去 GitLab 页面拿 Runner 注册信息

进入项目后台，一般路径是：

`Project > Settings > CI/CD > Runners`

然后你需要关注这几类信息：

- Runner 的注册入口
- GitLab 服务地址
- 项目关联方式
- 可选的标签 `tags`

如果页面版本有变化，不同版本的 GitLab/JiHuLab 文案可能不一样，但核心目的都是一样的：

- 把一台本地机器注册为这个项目可用的 Runner

### 6.5 在本机注册 Runner

在终端执行注册命令：

```bash
gitlab-runner register
```

执行过程中通常会依次询问这些内容：

1. GitLab instance URL
   - 比如：`https://jihulab.com`

2. Token
   - 填 GitLab 页面给你的注册 token 或认证信息

3. Runner name
   - 例如：`mac-local-ceshi`

4. Executor
   - 这里选：`shell`

5. Tags
   - 例如：`mac-local-ceshi`

如果你想一次性用命令完成，也可以是这种思路：

```bash
gitlab-runner register \
  --url "https://jihulab.com" \
  --executor "shell" \
  --description "mac-local-ceshi" \
  --tag-list "mac-local-ceshi"
```

注册完成后，Runner 的本地配置一般会写到：

```bash
~/.gitlab-runner/config.toml
```

### 6.6 查看 Runner 配置是否生成成功

注册完成后可以直接看配置文件：

```bash
ls -la ~/.gitlab-runner
sed -n '1,200p' ~/.gitlab-runner/config.toml
```

你当前机器上的关键信息就是：

- 配置目录：`~/.gitlab-runner/`
- 配置文件：`~/.gitlab-runner/config.toml`
- Runner 名称：`mac-local-ceshi`
- 执行器：`shell`

### 6.7 启动 Runner

如果只是临时手动启动，最直接的是：

```bash
gitlab-runner run
```

如果你希望显式指定工作目录，也可以：

```bash
gitlab-runner run --working-directory ~/.gitlab-runner
```

这类启动方式的特点是：

- 当前终端窗口不能关
- 关掉终端后 Runner 通常也会停止

### 6.8 把 Runner 作为服务启动

如果你不想每次都手动开终端，可以考虑把它装成后台服务：

```bash
gitlab-runner install
gitlab-runner start
```

常见辅助命令：

```bash
gitlab-runner stop
gitlab-runner uninstall
```

如果你是通过 Homebrew 管理服务，也可能会用到：

```bash
brew services start gitlab-runner
brew services stop gitlab-runner
brew services list
```

注意一点：

- 有些环境是“安装了二进制，但没有注册为系统服务”
- 有些环境是“手动 `run` 就能工作”

你这次找不到 Runner，最终又能重新运行起来，说明你之前很可能就是手动启动的，而不是作为常驻服务启动。

### 6.9 在 GitLab 中验证 Runner 是否在线

启动成功后，回到 GitLab/JiHuLab 页面检查：

`Project > Settings > CI/CD > Runners`

重点看两件事：

1. Runner 状态是否从 `offline` 变成 `online`
2. Runner 标签是否和 `.gitlab-ci.yml` 中的 `tags` 一致

比如你的配置里现在是：

```yaml
tags:
  - mac-local-ceshi
```

如果标签对不上，流水线任务就可能一直挂起。

### 6.10 用最小流水线验证 Runner

刚创建 Runner 时，不建议马上上复杂构建，先用最简单的任务验证：

```yaml
stages:
  - test

test-job:
  stage: test
  tags:
    - mac-local-ceshi
  script:
    - pwd
    - whoami
    - docker --version
```

如果这一步能成功，基本说明：

- Runner 在线
- 标签匹配
- Shell 执行器能正常工作

### 6.11 找不到 Runner 时，优先查这几个位置

如果以后你又忘了 Runner 在哪，优先查下面这些地方：

1. 查看可执行文件位置

```bash
which gitlab-runner
```

2. 查看配置目录

```bash
ls -la ~/.gitlab-runner
```

3. 查看配置文件

```bash
sed -n '1,200p' ~/.gitlab-runner/config.toml
```

4. 查看是否作为服务存在

```bash
launchctl list | grep gitlab
brew services list
```

### 6.12 常见问题排查

#### 问题 1：流水线一直 pending

优先检查：

- Runner 是否在线
- `.gitlab-ci.yml` 的 `tags` 是否和 Runner 一致
- 当前 Runner 是否允许执行该项目任务

#### 问题 2：Runner 在线，但任务执行失败

优先检查：

- 本机有没有安装 `docker`
- 本机用户是否有权限执行 `docker`
- 流水线脚本命令能不能在本机终端直接执行

#### 问题 3：终端关掉后 Runner 消失

原因通常是：

- 你是用 `gitlab-runner run` 手动启动的

解决思路：

- 重新手动启动
- 或改成后台服务方式运行

#### 问题 4：换了机器后 Runner 失效

常见处理方式：

- 在新机器重新安装 `gitlab-runner`
- 重新注册 Runner
- 更新新的标签和配置

#### 问题 5：token 泄漏

如果你把 `config.toml` 发给别人，或者误提交到仓库，建议立刻：

1. 去 GitLab 后台删除或重建对应 Runner
2. 重新生成认证信息
3. 重新注册本地 Runner

### 阶段 C：再做 Docker 化

1. 新建 `Dockerfile`
2. 选择合适的 Node 基础镜像
3. 在镜像里执行 `npm install`
4. 在镜像里执行 `npm run build`
5. 处理端口、监听地址、启动命令
6. 本地先验证：

```bash
docker build -t vue-cicd .
docker run -p 80:80 vue-cicd
```

### 阶段 D：把 Docker 构建接到 CI

1. 在 `.gitlab-ci.yml` 中定义 `build` 阶段
2. 在流水线中执行 `docker build`
3. 打印镜像列表确认构建成功
4. 限制 `main` 分支触发，保持流程稳定

## 7. 镜像构建完成后，如何真正跑起来并访问

到目前这一步，你已经可以在 CI 里把镜像构建出来。接下来如果目标是“让页面真正能打开”，就需要理解容器启动和端口映射。

### 7.1 当前项目为什么可以被访问

你现在的 `package.json` 里，预览命令是：

```json
"preview": "vite preview --port 80 --host 0.0.0.0"
```

这行配置有两个关键点：

1. `--port 80`
   - 表示容器里的服务监听 `80` 端口

2. `--host 0.0.0.0`
   - 表示服务监听所有网络接口，而不是只监听容器内部自己

这也是为什么你当前镜像启动后，外部可以通过 Docker 端口映射访问到页面。

### 7.2 运行容器时应该怎么填

如果是在 Docker Desktop 的“运行新容器”界面，结合你当前项目，建议这样填：

- `Container name`：`vue-cicd-container`
- `Host port`：`8080`
- 容器端口保持 `80/tcp`
- 卷：先不填
- 环境变量：先不填

这等价于下面的命令：

```bash
docker run -d --name vue-cicd-container -p 8080:80 vue-cicd:latest
```

启动后访问：

```text
http://localhost:8080
```

### 7.3 为什么这里填 8080

这里的 `8080` 不是固定值，可以自己决定。

需要区分两个端口：

- 容器内端口：当前项目是 `80`
- 宿主机端口：你自己决定，比如 `8080`、`3000`、`5000`

例如：

```bash
-p 8080:80
```

意思是：

- 访问宿主机 `8080`
- 转发到容器 `80`

所以你真正访问时用哪个端口，取决于你左边映射成什么：

- `8080:80` 就访问 `http://localhost:8080`
- `3000:80` 就访问 `http://localhost:3000`

之所以常推荐 `8080`，只是因为它常见、好记，而且通常不容易和系统默认服务冲突。

### 7.4 容器日志该怎么看

你看到的日志类似这样：

```text
> vue-cicd@0.0.0 preview
> vite preview --port 80 --host 0.0.0.0

➜  Local:   http://localhost:80/
➜  Network: http://172.17.0.2:80/
```

这几行的含义是：

1. 容器启动后执行了 `npm run preview`
2. 实际运行的是 `vite preview --port 80 --host 0.0.0.0`
3. 服务已经在容器内部的 `80` 端口监听成功

其中两行地址要这样理解：

- `Local: http://localhost:80/`
  - 指的是“容器内部自己访问自己”

- `Network: http://172.17.0.2:80/`
  - 指的是 Docker 内部网络给这个容器分配的地址

这两个地址通常都不是你在宿主机浏览器里主要输入的地址。

你在自己电脑浏览器里真正访问的，通常还是：

- `http://localhost:8080`

前提是你启动容器时映射的是 `8080:80`。

### 7.5 `0.0.0.0` 是什么意思

`0.0.0.0` 在这里可以理解成：

- 监听本机上的所有网络接口
- 谁从哪个网卡地址进来都接收

它不是一个给你浏览器直接访问的具体地址，而是一种“绑定方式”。

比如容器里可能有这些地址概念：

- `127.0.0.1`
- `172.17.x.x`
- 其他网卡地址

如果服务绑定 `0.0.0.0`，意思就是这些入口它都监听。

你可以把它记成一句话：

- `0.0.0.0 = 所有入口都监听`

### 7.6 `127.0.0.1` 是什么意思

`127.0.0.1` 表示：

- 当前这台机器自己
- 自己访问自己
- 不对外

`localhost` 在大多数情况下也会解析到 `127.0.0.1`。

但在 Docker 场景里很容易混淆：

- 宿主机里的 `127.0.0.1`，指的是宿主机自己
- 容器里的 `127.0.0.1`，指的是容器自己

它们不是同一个对象。

所以如果服务只监听 `127.0.0.1`，通常意味着：

- 容器自己能访问
- 宿主机通过端口映射不一定能访问

你可以把它记成：

- `127.0.0.1 = 我自己，不对外`

### 7.7 为什么只写 `vite preview` 往往不够

如果 `package.json` 里只写：

```json
"preview": "vite preview"
```

在本机直接调试时，很多时候可以正常使用。

但在 Docker 容器里想让外部访问时，通常不够稳，原因主要有两个：

1. 默认端口不一定是 `80`
   - Vite preview 默认常见端口是 `4173`

2. 默认监听地址不一定是 `0.0.0.0`
   - 容器外部访问可能失败

所以对于你现在这个项目，如果目标是“容器跑起来后能从浏览器访问”，更推荐显式写成：

```json
"preview": "vite preview --port 80 --host 0.0.0.0"
```

### 7.8 一条最核心的访问链路

你可以把当前访问过程记成下面这条链路：

1. 浏览器访问 `http://localhost:8080`
2. Docker 把宿主机 `8080` 转发到容器 `80`
3. 容器内的 `vite preview` 在 `0.0.0.0:80` 上监听
4. 页面成功返回

如果第 3 步服务不是监听 `0.0.0.0`，那么即使你做了端口映射，也可能还是访问不到。

### 7.9 当前这种方式适不适合正式部署

当前你这样做非常适合学习 CI/CD，因为它能帮助你完整理解：

- 镜像是怎么启动的
- 端口是怎么映射的
- 容器里的服务为什么有时能访问、有时不能访问

但如果以后进入更正式的生产部署，通常不会长期使用 `vite preview` 对外提供服务。

更常见的生产方案是：

- `npm run build` 产出 `dist/`
- 用 `Nginx` 托管静态文件
- 或把 `dist/` 部署到静态资源服务器

所以你现在这一步可以理解为：

- 已经成功完成“镜像可运行、页面可访问”的学习目标
- 下一步再继续升级成更标准的部署方式

## 8. 当前还没做完的 CD 部分

你现在已经完成了“本地 Runner + 本地 Docker 自动部署”的第一版 `CD`。下一阶段如果继续学习，建议按下面顺序推进：

1. 先确定部署目标
   - 部署到哪台服务器
   - 是 Docker 容器部署，还是静态文件部署

2. 让 CI 产出可发布制品
   - 自动构建 Docker 镜像
   - 自动推送到 JiHuLab Container Registry
   - 或产出 `dist/` 静态资源

3. 接入镜像仓库
   - 如 GitLab Container Registry
   - 或其他私有镜像仓库

4. 在流水线中增加完整发布阶段
   - `build`
   - `push`
   - `pull`
   - `deploy`

5. 让部署自动执行
   - 推送到 `main` 自动部署测试环境或本地环境
   - 打标签后部署正式环境

6. 增加回滚和环境变量管理
   - 镜像版本号
   - 服务器地址
   - SSH 密钥
   - 生产配置

## 9. 我对当前仓库的补充观察

为了方便你后面继续做 CD，这里补充两点当前现状：

- 当前项目仍然保留了较多 Vue 官方模板内容，业务页面还没有开始建设
- 当前重点是 CI/CD 学习，没有问题，后续完全可以在这个项目上继续做部署实验

另外，当前仓库里的 `README.md` 看起来还保留了合并冲突标记，后面如果你愿意，可以单独清理一下，但这不影响你继续学习 CI/CD。

## 10. 一句话总结

到现在为止，这个项目已经完成了“前端项目初始化 + Docker 化 + GitLab CI + 本地自动部署 + JiHuLab 镜像仓库接通 + Registry 版 CD 脚本原理理解 + Nginx 静态部署”的学习闭环。对这个练习项目来说，核心目标已经完整达成，后续即使不再继续扩展，也已经具备了一条比较完整的前端 CI/CD 学习链路。
