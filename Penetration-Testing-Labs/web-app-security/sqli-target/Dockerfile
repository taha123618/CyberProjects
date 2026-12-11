FROM python:3.12-alpine

WORKDIR /app
RUN pip install --no-cache-dir "flask==3.1.1"
COPY app.py /app/app.py

EXPOSE 5000
USER nobody

CMD ["python", "app.py"]
