# HW9: container image for the HW4/HW9 file web server
FROM python:3.12-slim

# install the Google client libraries first, so this layer is cached between code changes
WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY web_server.py .

# run as an unprivileged user; port 8080 does not need root
RUN useradd --system --uid 10001 app
USER 10001

ENV PORT=8080 PYTHONUNBUFFERED=1
EXPOSE 8080
CMD ["python", "web_server.py"]
