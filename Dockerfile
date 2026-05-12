FROM node:20-alpine

WORKDIR /app
# 复制 package.json 到工作目录
#COPY package.json  ./
# 复制 package-lock.json 和 package.json 到工作目录
COPY package*.json  ./

# 安装依赖
RUN npm ci
# 复制项目代码到工作目录 排除 ignore 中的文件
COPY . .
RUN npm run build

EXPOSE 80
# preview命令 要求必须先构建项目
CMD ["npm", "run", "preview"]
