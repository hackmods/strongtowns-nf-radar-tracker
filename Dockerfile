FROM nginx:1.27-alpine

COPY nginx.conf /etc/nginx/conf.d/default.conf

WORKDIR /usr/share/nginx/html
RUN rm -f index.html 50x.html
COPY index.html results.html guide.html accessibility.html ./
COPY styles.css results.css guide.css app.js results.js ./
COPY logo.png favicon.ico ./
COPY data ./data/

EXPOSE 80
