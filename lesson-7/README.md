# Домашнє завдання 7 — Helm і Django в Amazon EKS

Terraform створює EKS із двома worker nodes у приватних підмережах VPC з уроку 5, приватний ECR для Django та Metrics Server для HPA. Helm розгортає образ з уроку 4 і відкриває Django через публічний Classic Load Balancer у тих самих публічних підмережах.

`lesson-7` використовує наявні S3 bucket, таблицю DynamoDB і VPC. Модулі цих ресурсів залишаються в `lesson-5/modules/`. Нові ресурси мають окремий state `lesson-7/terraform.tfstate`.

## Підготовка

Потрібні PowerShell 7.4+, Terraform 1.13.x, AWS CLI, Docker, kubectl і Helm. VPC з уроку 5 має бути розгорнута, а її state — збережений у S3. Використовуйте навчальний AWS-акаунт, регіон `us-west-2` і профіль, який може читати state та створювати IAM, EKS і ECR ресурси. Для команд `kubectl` використовуйте IAM-ідентичність, яка створила кластер. Вона отримує адміністративний доступ під час створення EKS.

Почніть із кореня репозиторію. Підставте свою публічну IPv4-адресу, ім’я наявного бакета й ARN ролі. Ролі для push, крім доступу до репозиторію ECR, потрібен дозвіл `ecr:GetAuthorizationToken` в IAM.

~~~powershell
Set-Location lesson-7
$env:AWS_PROFILE = "lesson-5"
$env:TF_VAR_state_bucket_name = "your-existing-state-bucket"
$env:TF_VAR_ecr_image_role_arn = "arn:aws:iam::123456789012:role/your-image-role"
$env:TF_VAR_eks_api_public_cidr = "YOUR_PUBLIC_IPV4/32"

terraform init "-backend-config=bucket=$env:TF_VAR_state_bucket_name"
terraform fmt -check -recursive
terraform validate
terraform plan
terraform apply

$cluster = terraform output -raw cluster_name
aws eks update-kubeconfig --region us-west-2 --name $cluster
kubectl get nodes
kubectl -n kube-system rollout status deployment/metrics-server --timeout=5m
kubectl top nodes
~~~

Дочекайтеся стану `Ready` у вузлів. Перші метрики можуть з’явитися із затримкою. [Metrics Server в EKS](https://docs.aws.amazon.com/eks/latest/userguide/metrics-server.html)

## Завантаження образу Django

У цьому блоці профіль AWS має використовувати роль, якій дозволено push до ECR. Щоб далі використовувати kubectl, поверніть профіль, під яким створили кластер, якщо він був інший.

~~~powershell
$repo = terraform output -raw ecr_repository_url
$registry = ($repo -split "/")[0]
$tag = "lesson-7"

aws ecr get-login-password --region us-west-2 | docker login --username AWS --password-stdin $registry
docker build --platform linux/amd64 -t "${repo}:${tag}" ../lesson-4
docker push "${repo}:${tag}"
aws ecr describe-images --region us-west-2 --repository-name lesson-7-ecr --image-ids "imageTag=$tag"
~~~

## Розгортання Helm

Chart використовує PostgreSQL 16, як у Docker Compose з уроку 4. Один Pod бази зберігає дані в `emptyDir`. Після заміни Pod база створиться знову і міграції потрібно буде повторити. `DJANGO_DEBUG`, `DJANGO_ALLOWED_HOSTS`, адреса, порт, ім’я бази й користувач надходять з ConfigMap. `DJANGO_SECRET_KEY` і `POSTGRES_PASSWORD` надходять із Secret у тому самому namespace. Створіть його один раз для нового середовища.

~~~powershell
kubectl create namespace lesson-7

@{
  apiVersion = "v1"
  kind = "Secret"
  metadata = @{ name = "django-secrets"; namespace = "lesson-7" }
  type = "Opaque"
  stringData = @{
    DJANGO_SECRET_KEY = [Convert]::ToHexString([System.Security.Cryptography.RandomNumberGenerator]::GetBytes(32))
    POSTGRES_PASSWORD = [Convert]::ToHexString([System.Security.Cryptography.RandomNumberGenerator]::GetBytes(32))
  }
} | ConvertTo-Json -Depth 4 | kubectl create -f -

$values = @{
  image = @{ repository = $repo; tag = $tag }
  service = @{ publicSubnetIds = (terraform output -json public_subnet_ids | ConvertFrom-Json -NoEnumerate) }
  config = @{ DJANGO_ALLOWED_HOSTS = "localhost,127.0.0.1" }
}
$values | ConvertTo-Json -Depth 5 | Set-Content -Encoding utf8NoBOM values.local.json

helm lint ./charts/django-app -f values.local.json
helm upgrade --install django ./charts/django-app -n lesson-7 -f values.local.json --wait --timeout 15m
kubectl -n lesson-7 exec deployment/django -- python manage.py migrate --noinput
kubectl -n lesson-7 get service django
~~~

AWS повертає публічне DNS-ім’я балансувальника в колонці `EXTERNAL-IP`. Якщо там `<pending>`, дочекайтеся адреси. Явний список публічних підмереж дозволяє використати VPC з уроку 5 без змін її тегів. [Service Controller для AWS](https://cloud-provider-aws.sigs.k8s.io/service_controller/)

Після появи DNS-імені додайте його до `DJANGO_ALLOWED_HOSTS` і оновіть release.

~~~powershell
$hostName = kubectl -n lesson-7 get service django -o "jsonpath={.status.loadBalancer.ingress[0].hostname}"

if ($hostName) {
  $values.config.DJANGO_ALLOWED_HOSTS = "localhost,127.0.0.1,$hostName"
  $values | ConvertTo-Json -Depth 5 | Set-Content -Encoding utf8NoBOM values.local.json
  helm upgrade django ./charts/django-app -n lesson-7 -f values.local.json --wait --timeout 10m
  curl.exe --fail "http://$hostName/"
}
~~~

## Перевірка ConfigMap та HPA

~~~powershell
kubectl -n lesson-7 get deployment,pods,service,hpa
kubectl -n lesson-7 get configmap django-config -o yaml
kubectl -n lesson-7 exec deployment/django -- printenv POSTGRES_HOST
kubectl -n lesson-7 top pods
kubectl -n lesson-7 get hpa django --watch
~~~

Браузер має показати повідомлення про успішне підключення Django до PostgreSQL. HPA підтримує від 2 до 6 реплік Django з цільовим середнім CPU 70% від CPU requests. Для демонстрації в окремому вікні надішліть запити до свого застосунку. Спостерігайте за CPU та числом реплік у першому вікні. Щоб зупинити навантаження, видаліть тестовий Pod. [Механізм HPA у Kubernetes](https://kubernetes.io/docs/concepts/workloads/autoscaling/horizontal-pod-autoscale/)

~~~powershell
kubectl -n lesson-7 run load-test --image=busybox:1.37 --restart=Never -- sh -c 'for i in 1 2 3 4 5 6 7 8; do (while true; do wget -q -O /dev/null --header="Host: localhost" http://django/; done) & done; wait'
# Після перевірки
kubectl -n lesson-7 delete pod load-test
~~~

## Видалення ресурсів

Спочатку видаліть Helm release і дочекайтеся видалення його Classic Load Balancer у AWS Console. Перевірте, що образ збережено, якщо він ще потрібен. Видаліть образи з `lesson-7-ecr` перед видаленням ECR та перегляньте план знищення.

~~~powershell
helm uninstall django -n lesson-7 --wait
kubectl -n lesson-7 delete secret django-secrets
aws ecr batch-delete-image --region us-west-2 --repository-name lesson-7-ecr --image-ids "imageTag=$tag"
terraform plan -destroy
terraform destroy
~~~

Ці команди стосуються ресурсів уроку 7. VPC, S3 bucket і таблиця DynamoDB належать конфігурації уроку 5.

## Стан домашнього завдання

Файли підготовлено в локальній гілці `lesson-7`. Розгортання в AWS, завантаження образу та перевірка HPA очікують запуску. Для здачі після перевірки потрібні посилання на опубліковану гілку і ZIP-архів `ДЗ7_ПІБ.zip` із вашим ПІБ.
