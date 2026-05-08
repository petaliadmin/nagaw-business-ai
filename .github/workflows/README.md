# GitHub Actions — required secrets

Configure these in **Settings → Secrets and variables → Actions** of the repo.

## Backend deploy (`backend-deploy.yml`)

| Secret               | Description                                                               |
| -------------------- | ------------------------------------------------------------------------- |
| `DOCKERHUB_USERNAME` | Docker Hub username (image will be `<username>/nagaw-backend`).           |
| `DOCKERHUB_TOKEN`    | Docker Hub access token (Account Settings → Security → New Access Token). |
| `EC2_HOST`           | Public IP or DNS of the EC2 instance.                                     |
| `EC2_USER`           | SSH user (e.g. `ubuntu`, `ec2-user`).                                     |
| `EC2_SSH_KEY`        | Full private key content (PEM, including header/footer) for SSH login.    |

### EC2 prerequisites (one-time)

```bash
# on the instance
sudo mkdir -p /opt/nagaw
sudo chown $USER:$USER /opt/nagaw
# install docker + compose plugin if not done
curl -fsSL https://get.docker.com | sh
sudo usermod -aG docker $USER

# upload your production .env once (NOT via the workflow)
scp .env ec2-user@<EC2_HOST>:/opt/nagaw/.env
```

The workflow only ships `docker-compose*.yml` and `infra/`; the `.env` (with secrets, DB URIs, JWT keys, WhatsApp tokens, etc.) must already exist on the host at `/opt/nagaw/.env`.

Open security group ports as needed: `80/443` (nginx), `3000` (backend, optional if behind nginx), `3001` (Grafana), `9090` (Prometheus, restrict to your IP).

## Mobile APK (`mobile-apk.yml`)

| Secret                  | Description                                            |
| ----------------------- | ------------------------------------------------------ |
| `AWS_ACCESS_KEY_ID`     | IAM user access key with `s3:PutObject` on the bucket. |
| `AWS_SECRET_ACCESS_KEY` | Matching secret.                                       |
| `AWS_REGION`            | Bucket region, e.g. `eu-west-3`.                       |
| `S3_APK_BUCKET`         | Bucket name (no `s3://` prefix).                       |

### S3 bucket layout

```
s3://<bucket>/releases/android/
├── 1.0.0+42-a1b2c3d/
│   ├── app-release.apk
│   ├── app-arm64-v8a-release.apk
│   ├── app-armeabi-v7a-release.apk
│   ├── app-x86_64-release.apk
│   └── version.txt
└── latest/
    ├── app-release.apk
    └── version.txt
```

### Minimal IAM policy

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": ["s3:PutObject", "s3:PutObjectAcl", "s3:GetObject"],
      "Resource": "arn:aws:s3:::<bucket-name>/releases/android/*"
    }
  ]
}
```

If you want public download links for testers, enable the bucket's **Block Public Access** off and either set per-object ACL `public-read` (add `--acl public-read` to `aws s3 cp` in the workflow) or use a bucket policy granting `s3:GetObject` on `releases/android/*`.
