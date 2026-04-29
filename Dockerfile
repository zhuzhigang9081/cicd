FROM node:20-alpine

WORKDIR /app
# 复制 package.json 和 package-lock.json 到工作目录
COPY package*.json  ./

RUN npm install 
# 复制项目代码到工作目录 排除 ignore 中的文件
COPY . .

EXPOSE 80

CMD ["npm", "run", "build:only"]
