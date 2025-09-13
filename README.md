# AWS EC2上のSquidプロキシサーバー

このTerraformコードは、AWS EC2上にSquidプロキシサーバーを構築します。

## 前提条件

- Terraform >= 1.0
- AWS CLI設定済み（適切なIAM権限を持つ）
- SSHキーペア

## デプロイ手順

### 1. リポジトリのクローンまたはファイルの準備

```bash
# 必要に応じてディレクトリを作成
mkdir squid-proxy-server && cd squid-proxy-server
```

### 2. SSHキーペアの作成

```bash
ssh-keygen -t rsa -b 4096 -f ~/.ssh/squid-proxy-key
```

### 3. 設定ファイルの準備

```bash
# terraform.tfvarsを作成
cp terraform.tfvars.example terraform.tfvars
```

`terraform.tfvars`を編集して、以下の値を設定してください：
- `public_key`: 生成したSSH公開鍵の内容
- `allowed_ssh_cidr`: SSH接続を許可するIPレンジ（セキュリティのため制限推奨）
- `allowed_proxy_cidr`: プロキシ使用を許可するIPレンジ
- `proxy_username`: プロキシ認証用のユーザー名
- `proxy_password`: プロキシ認証用のパスワード

### 4. Terraformの実行

```bash
# 初期化
terraform init

# プランの確認
terraform plan

# デプロイ
terraform apply
```

### 5. プロキシサーバーの使用

デプロイ完了後、以下の情報が表示されます：
- `squid_proxy_public_ip`: プロキシサーバーのパブリックIP
- `proxy_configuration_example`: プロキシ設定例

## プロキシの使用方法

### ブラウザ設定
- プロキシサーバー: `{public_ip}`
- ポート: `3128`
- プロトコル: HTTP

### コマンドライン設定

認証なしの場合：
```bash
export http_proxy=http://{public_ip}:3128
export https_proxy=http://{public_ip}:3128
```

認証ありの場合：
```bash
export http_proxy=http://username:password@{public_ip}:3128
export https_proxy=http://username:password@{public_ip}:3128
```

### curlでのテスト

認証なしの場合：
```bash
curl --proxy 13.114.22.187:3128 http://httpbin.org/ip
```

認証ありの場合：
```bash
curl --proxy-user ymktmk:12345678 --proxy 13.114.22.187:3128 http://httpbin.org/ip
```

## SSH接続

```bash
ssh -i ~/.ssh/squid-proxy-key ec2-user@{public_ip}
```

## Squidログの確認

```bash
# アクセスログ
sudo tail -f /var/log/squid/access.log

# エラーログ
sudo tail -f /var/log/squid/cache.log
```

## セキュリティ考慮事項

- `allowed_ssh_cidr`と`allowed_proxy_cidr`を適切なIPレンジに制限することを強く推奨
- 不要になったリソースは`terraform destroy`で削除
- 定期的にSquidとOSのセキュリティアップデートを実施

## 費用

- t3.microスポットインスタンス: 約$2-4/月（オンデマンドの60-70%削減）
- データ転送料金: 使用量に応じて追加

注意: スポットインスタンスは需要により中断される可能性があります

## リソースの削除

```bash
terraform destroy
```

## カスタマイズ

Squid設定をカスタマイズする場合は、`main.tf`の`user_data`セクション内のSquid設定を編集してください。
