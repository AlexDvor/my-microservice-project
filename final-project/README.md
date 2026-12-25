# Фінальний проєкт — DevOps на AWS

Terraform описує окрему VPC, EKS, ECR та PostgreSQL у RDS або Aurora. Jenkins збирає Django через Kaniko і публікує образ в ECR. Argo CD застосовує Helm-чарт із GitOps. Prometheus збирає метрики Kubernetes, а Grafana показує їх у готових дашбордах.

~~~mermaid
flowchart LR
    A["GitHub · final-project"] --> B["Jenkins · Kaniko в EKS"]
    B --> C["Amazon ECR"]
    B --> D["django-gitops · main · charts/final-django"]
    D --> E["Argo CD"]
    E --> F["Django в EKS"]
    C --> F
    F --> G["RDS або Aurora PostgreSQL"]
    H["AWS Secrets Manager"] --> I["External Secrets Operator"]
    I --> F
    J["Prometheus"] --> K["Grafana"]
~~~

GitOps використовує `main` і шлях `charts/final-django`. Чарт попереднього уроку має свій шлях `charts/django-app`. [GitOps-репозиторій](https://github.com/AlexDvor/django-gitops)

## Структура

| Каталог | Призначення |
| --- | --- |
| `bootstrap/` | Створює S3 і таблицю блокувань DynamoDB. State цього етапу локальний |
| `final-project/` | Створює VPC, EKS, ECR і базу. State у S3 під ключем `final-project/infrastructure.tfstate` |
| `platform/` | Встановлює EBS CSI, Jenkins, Argo CD, External Secrets, Cluster Autoscaler, Prometheus і Grafana. State у S3 під ключем `final-project/platform.tfstate` |
| `modules/` | Модулі для AWS і Helm |
| `charts/django-app/` | Початковий чарт для GitOps |
| `Jenkinsfile` у цьому каталозі | Pipeline фінального проєкту |

Вузли EKS і база працюють у приватних підмережах. Kubernetes API доступний із дозволеного CIDR, а порт PostgreSQL відкритий для Security Group вузлів EKS. Jenkins має IAM-доступ на запис в один ECR, External Secrets — на читання одного секрету RDS. Jenkins, Argo CD, Grafana і Django доступні через `kubectl port-forward`.

## 1. Підготовка GitOps

Для Jenkins job і викладача опублікуйте гілку `final-project`. У GitOps-репозиторій один раз скопіюйте фінальний чарт. Виконайте з кореня основного репозиторію. Якщо локальна копія GitOps вже існує, використайте її шлях і пропустіть `git clone`.

~~~powershell
$env:TF_VAR_gitops_repo_url = "https://github.com/AlexDvor/django-gitops.git"
$gitops = Join-Path (Split-Path (Get-Location).Path -Parent) 'django-gitops'
git clone --branch main $env:TF_VAR_gitops_repo_url $gitops

New-Item -ItemType Directory -Force -Path (Join-Path $gitops 'charts') | Out-Null
Copy-Item -Recurse final-project/charts/django-app (Join-Path $gitops 'charts/final-django')
git -C $gitops add -- charts/final-django
git -C $gitops commit -m "Add final Django Helm chart"
git -C $gitops push origin main
~~~

Перший успішний build замінить `image.tag: bootstrap` реальним тегом. До цього чарт створює налаштування, Service і ExternalSecret, а Deployment, HPA та міграції з’являться під час синхронізації після build.

## 2. Бекенд і AWS

Потрібні Terraform 1.5+, PowerShell 7.4+, AWS CLI, Git і kubectl. AWS-профіль має доступ до створення VPC, EKS, RDS, ECR, IAM і бекенду. Для цієї конфігурації потрібен регіон із трьома Availability Zones. Почніть із кореня основного репозиторію та підставте значення свого акаунта.

~~~powershell
$env:AWS_PROFILE = "your-aws-profile"
$env:TF_VAR_aws_region = "us-west-2"
$env:TF_VAR_state_bucket_name = "your-unique-final-state-bucket"
$env:TF_VAR_lock_table_name = "final-devops-locks"
$env:TF_VAR_eks_api_public_cidr = "YOUR_PUBLIC_IPV4/32"
$env:TF_VAR_gitops_repo_url = "https://github.com/AlexDvor/django-gitops.git"

terraform -chdir=final-project/bootstrap init
terraform -chdir=final-project/bootstrap validate
terraform -chdir=final-project/bootstrap plan
terraform -chdir=final-project/bootstrap apply

$backend = @(
  "-backend-config=bucket=$env:TF_VAR_state_bucket_name"
  "-backend-config=region=$env:TF_VAR_aws_region"
  "-backend-config=dynamodb_table=$env:TF_VAR_lock_table_name"
)
terraform -chdir=final-project init @backend
terraform -chdir=final-project validate
terraform -chdir=final-project plan
terraform -chdir=final-project apply

$cluster = terraform -chdir=final-project output -raw cluster_name
aws eks update-kubeconfig --region $env:TF_VAR_aws_region --name $cluster
kubectl get nodes
~~~

Типово створюється RDS PostgreSQL. Для нового середовища `TF_VAR_use_aurora=true` обирає Aurora PostgreSQL із writer. `TF_VAR_database_multi_az=true` додає резерв у RDS або reader в Aurora. Інші параметри, зокрема клас бази й вузлів, описані в [змінних інфраструктури](variables.tf). Для стабільної версії PostgreSQL задайте `database_engine_version` точною версією, доступною для вибраного режиму, класу й регіону. Зміна режиму на створеній базі потребує окремої міграції даних.

## 3. Сервіси у кластері

Перед Helm створіть три Secrets один раз у новому середовищі. Паролі вводяться локально. Ключ Django генерується в цій сесії. Пароль PostgreSQL створює RDS, а External Secrets синхронізує його для Django. У навчальному прикладі Django використовує обліковий запис, який створив RDS. Після ротації пароля перевірте синхронізацію ExternalSecret і перезапустіть Deployment, щоб контейнери перечитали змінні середовища.

~~~powershell
function New-FinalSecret($namespace, $name, $values) {
  @{
    apiVersion = "v1"
    kind = "Secret"
    metadata = @{ namespace = $namespace; name = $name }
    stringData = $values
  } | ConvertTo-Json -Depth 4 | kubectl create -f -
}

foreach ($namespace in @("jenkins", "monitoring", "django")) {
  kubectl create namespace $namespace --dry-run=client -o yaml | kubectl apply -f -
}

New-FinalSecret "jenkins" "jenkins-admin" @{
  "jenkins-admin-user" = "admin"
  "jenkins-admin-password" = (Read-Host "Пароль Jenkins" -MaskInput)
}
New-FinalSecret "monitoring" "grafana-admin" @{
  "admin-user" = "admin"
  "admin-password" = (Read-Host "Пароль Grafana" -MaskInput)
}
New-FinalSecret "django" "django-app-secret" @{
  "DJANGO_SECRET_KEY" = [Convert]::ToHexString([System.Security.Cryptography.RandomNumberGenerator]::GetBytes(32))
}

terraform -chdir=final-project/platform init @backend
terraform -chdir=final-project/platform validate
terraform -chdir=final-project/platform plan
terraform -chdir=final-project/platform apply

kubectl get all -n jenkins
kubectl get all -n argocd
kubectl get all -n monitoring
~~~

Команди використовують `$backend` і `TF_VAR_*` із попереднього кроку. Для приватного GitOps підключіть його в **Settings → Repositories** в Argo CD з обліковими даними на читання.

## 4. Перевірка CI/CD

Запускайте port-forward в окремих терміналах.

~~~powershell
kubectl -n jenkins port-forward svc/jenkins 8080:8080
kubectl -n argocd port-forward svc/argocd-server 8081:443
~~~

Відкрийте Jenkins на `http://localhost:8080`. Додайте **Username with password** credential з ID `gitops-writer` і токеном GitHub із правом запису лише до GitOps-репозиторію. Для читання приватного основного репозиторію задайте окремий credential в SCM job. Створіть **Pipeline script from SCM** для основного репозиторію, вкажіть `*/final-project` і Script Path `final-project/Jenkinsfile`. Запустіть **Build Now**. Після першого build Jenkins автоматично перевірятиме зміни в гілці.

Для входу в Argo CD відкрийте `https://localhost:8081` та використайте ім’я `admin`. Початковий пароль можна прочитати локально.

~~~powershell
$password = kubectl -n argocd get secret argocd-initial-admin-secret -o "jsonpath={.data.password}"
[Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($password))
Remove-Variable password
~~~

Для демонстрації звірте тег у ECR, `charts/final-django/values.yaml` та Deployment. У застосунку Argo CD `django` перевірте `Synced` і `Healthy`. Після готовності Deployment Job `PostSync` застосовує міграції.

~~~powershell
$ecr = terraform -chdir=final-project output -raw ecr_repository_url
aws ecr describe-images --repository-name (($ecr -split '/', 2)[1]) --region $env:TF_VAR_aws_region
kubectl -n argocd get application django
kubectl -n django get externalsecret,hpa,pods
kubectl -n django get deployment django -o "jsonpath={.spec.template.spec.containers[0].image}"
kubectl -n django port-forward svc/django 8000:80
~~~

На `http://localhost:8000` очікується повідомлення про підключення Django до PostgreSQL. Власний домен для перевірки через port-forward не потрібен.

## 5. Моніторинг і масштабування

~~~powershell
kubectl -n monitoring port-forward svc/grafana 3000:80
kubectl -n monitoring get prometheus,servicemonitors,svc
kubectl -n monitoring port-forward svc/prometheus-operated 9090:9090
kubectl -n django get hpa
kubectl -n kube-system logs deployment/cluster-autoscaler --tail=50
~~~

Відкрийте Grafana на `http://localhost:3000` під `admin` і перегляньте **Kubernetes / Compute Resources / Namespace (Pods)** для namespace `django`. У Prometheus на `http://localhost:9090` перевірте запити `up` і `kube_deployment_status_replicas_available{namespace="django"}`. HPA задає від 2 до 6 Pod за цільового CPU 70%. Група EKS стартує з 2 вузлів і може зрости до 4, коли Pod бракує ресурсів для розміщення. [Cluster Autoscaler в EKS](https://docs.aws.amazon.com/eks/latest/best-practices/cas.html) · [kube-prometheus-stack](https://artifacthub.io/packages/helm/prometheus-community/kube-prometheus-stack/85.1.0)

## 6. Видалення та здача

Очищайте ресурси у зворотному порядку. Збережіть потрібні дані Jenkins, приберіть його release і PVC, поки працює EBS CSI. Переконайтеся, що потрібні образи ECR збережені, і спорожніть реєстр. Після перегляду плану видаліть `platform` і лише потім AWS-інфраструктуру.

~~~powershell
helm uninstall jenkins -n jenkins --wait
kubectl -n jenkins get pvc
~~~

Якщо PVC ще є, видаліть його за іменем до видалення платформи. Потім перегляньте план і видаліть сервіси.

~~~powershell
terraform -chdir=final-project/platform plan -destroy
terraform -chdir=final-project/platform destroy
~~~

База типово захищена від видалення. Щоб дозволити видалення, застосуйте `database_deletion_protection=false` окремим планом, потім перегляньте `terraform -chdir=final-project plan -destroy` і виконайте `terraform -chdir=final-project destroy`. Фінальний snapshot бази лишається в AWS. Збережіть потрібні state-файли, перш ніж очищати бекенд.

До `terraform -chdir=final-project/bootstrap destroy` переходьте після завершення обох віддалених state. Щоб видалити версіонований S3 bucket, спочатку спорожніть його, включно з попередніми версіями й маркерами видалення. Для повторного розгортання почніть із `bootstrap`.

Для LMS потрібні [посилання на гілку `final-project`](https://github.com/AlexDvor/my-microservice-project/tree/final-project) і ZIP `final_DevOps_ПІБ.zip`. У коментарі можна додати [фінальний чарт у GitOps](https://github.com/AlexDvor/django-gitops/tree/main/charts/final-django) після його публікації.

Поточний стан роботи: файли підготовлено локально. Розгортання AWS, прогін CI/CD і перевірка дашбордів потребують живого середовища.

