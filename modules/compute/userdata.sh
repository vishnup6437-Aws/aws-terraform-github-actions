#!/bin/bash
set -euo pipefail

# Install Nginx with retry mechanism
for attempt in {1..5}; do
  if dnf install -y nginx; then break; fi
  if [ "$attempt" -eq 5 ]; then exit 1; fi
  sleep 10
done

# Create custom landing page
cat > /usr/share/nginx/html/index.html <<'HTML'
<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>GUVI Project 03 | Vishnu P</title>
  <style>
    * { box-sizing: border-box; }

    body {
      margin: 0;
      min-height: 100vh;
      display: grid;
      place-items: center;
      background: radial-gradient(circle at top right, #164554, #081426 70%);
      color: #f3f7ff;
      font: 18px/1.6 system-ui, sans-serif;
    }

    main {
      width: min(88%, 740px);
      padding: 48px 0;
    }

    small {
      color: #62e6ca;
      letter-spacing: 2px;
      font-weight: bold;
    }

    h1 {
      font-size: clamp(38px, 7vw, 76px);
      line-height: 1.1;
      margin: 24px 0;
    }

    p {
      color: #c2d2e8;
      max-width: 52ch;
    }

    footer {
      border-top: 1px solid #375063;
      margin-top: 40px;
      padding-top: 18px;
    }
  </style>
</head>

<body>
  <main>
    <small>GUVI PROJECT 03</small>

    <h1>Hello from Amazon EC2</h1>

    <p>
      Terraform provisioned this web server through GitHub Actions.
      On first boot, EC2 User Data installed Nginx and published this page.
    </p>

    <footer>
      Vishnu P &middot; AWS Cloud &amp; DevOps
    </footer>
  </main>
</body>
</html>
HTML

# Set website file permissions
chmod 644 /usr/share/nginx/html/index.html

# Validate Nginx configuration
nginx -t

# Start and enable Nginx
systemctl enable --now nginx

# Verify custom landing page
curl -fsS --retry 5 --retry-connrefused http://127.0.0.1/ | grep -F 'GUVI PROJECT 03'
