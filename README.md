# Домашнє завдання 8–9 — Jenkins і Argo CD

Навчальний CI/CD для Django з уроку 4 у кластері EKS з уроку 7. Terraform встановлює Jenkins і Argo CD через Helm, а для сховища Jenkins додає EBS CSI Driver і StorageClass `jenkins-gp3`.

~~~mermaid
flowchart LR
    A["Гілка lesson-8-9 · Django і Dockerfile"] --> B["Jenkins · Git і Kaniko"]
    B -->|"Публікація образу"| C["Amazon ECR"]
    B -->|"Оновлення image.tag"| D["Окремий GitOps-репозиторій · main"]
    D -->|"Автоматична синхронізація"| E["Argo CD"]
    E --> F["Django в EKS"]
    C -->|"Завантаження образу"| F
~~~

## 1. Перед запуском

Потрібні Terraform 1.5+, AWS CLI, Git, kubectl і PowerShell 7.4+. Уроки 5 і 7 мають бути розгорнуті в AWS. [Інструкція уроку 7](lesson-7/README.md)

`lesson-8-9` читає назву EKS, URL ECR та публічні підмережі зі state уроку 7 і використовує його IAM OIDC provider. State цього завдання зберігається під окремим ключем `lesson-8-9/terraform.tfstate` у бакеті уроку 5. Використовуйте AWS-профіль із доступом до state, IAM, EKS і ECR та правами адміністратора вже створеного кластера. Публічний API EKS має дозволяти ваш CIDR.

Потрібні два репозиторії. Код і Jenkinsfile публікуються у гілці `lesson-8-9` поточного репозиторію. У другому репозиторії GitHub, наприклад `django-gitops`, гілка `main` містить лише файли розгортання. Для першого запуску створіть його з початковим README, щоб існувала `main`. Публічний GitOps-репозиторій можна читати без токена. Для приватного виконайте додатковий крок нижче.

## 2. Скопіювати початковий чарт у GitOps

Виконайте з кореня поточного репозиторію. У GitOps-репозиторії має вийти шлях `charts/django-app/values.yaml`. Тег `bootstrap` у файлі є початковим значенням. Перший успішний Jenkins build замінить його реальним тегом.

~~~powershell
$env:TF_VAR_gitops_repo_url = "https://github.com/YOUR-USER/django-gitops.git"
$gitopsCheckout = Join-Path (Split-Path (Get-Location).Path -Parent) 'django-gitops'
git clone --branch main $env:TF_VAR_gitops_repo_url $gitopsCheckout
New-Item -ItemType Directory -Force (Join-Path $gitopsCheckout 'charts') | Out-Null
Copy-Item -Recurse lesson-8-9/charts/django-app (Join-Path $gitopsCheckout 'charts')

git -C $gitopsCheckout add -- charts/django-app
git -C $gitopsCheckout commit -m "Add Django Helm chart"
git -C $gitopsCheckout push origin main
~~~

## 3. Секрети та Terraform

Запустіть з кореня репозиторію. Задайте свій AWS-профіль і бакет. Регіон має збігатися з уроком 7. Конфігурація попередніх уроків використовує `us-west-2`.

~~~powershell
$env:AWS_PROFILE = "YOUR-AWS-PROFILE"
$env:TF_VAR_state_bucket_name = "YOUR-EXISTING-STATE-BUCKET"
$env:TF_VAR_aws_region = "us-west-2"

$cluster = terraform -chdir=lesson-7 output -raw cluster_name
aws eks update-kubeconfig --region $env:TF_VAR_aws_region --name $cluster
kubectl get nodes
~~~

Якщо каталогу `lesson-7` ще не налаштовували на цій машині, спочатку виконайте в ньому `terraform init "-backend-config=bucket=$env:TF_VAR_state_bucket_name"`. Для встановлення Jenkins створіть `jenkins-admin`. Django читає ключ і пароль PostgreSQL зі свого Secret. Створюйте ці Secrets один раз у новому середовищі.

~~~powershell
kubectl create namespace jenkins --dry-run=client -o yaml | kubectl apply -f -
kubectl create namespace lesson-8-9 --dry-run=client -o yaml | kubectl apply -f -

$adminPassword = Read-Host "Пароль адміністратора Jenkins" -MaskInput
@{
  apiVersion = "v1"
  kind = "Secret"
  metadata = @{ name = "jenkins-admin"; namespace = "jenkins" }
  stringData = @{ "jenkins-admin-user" = "admin"; "jenkins-admin-password" = $adminPassword }
} | ConvertTo-Json -Depth 4 | kubectl create -f -
Remove-Variable adminPassword

@{
  apiVersion = "v1"
  kind = "Secret"
  metadata = @{ name = "django-secrets"; namespace = "lesson-8-9" }
  stringData = @{
    DJANGO_SECRET_KEY = [Convert]::ToHexString([System.Security.Cryptography.RandomNumberGenerator]::GetBytes(32))
    POSTGRES_PASSWORD = [Convert]::ToHexString([System.Security.Cryptography.RandomNumberGenerator]::GetBytes(32))
  }
} | ConvertTo-Json -Depth 4 | kubectl create -f -
~~~

Застосуйте Terraform. Версії чартів Jenkins і Argo CD мають значення за замовчуванням. URL ECR та підмережі передаються з попереднього state, а `gitops_repo_url` — зі змінної середовища кроку 2. Якщо EBS CSI вже встановлено в цьому кластері, узгодьте його з чинним Terraform state перед застосуванням. [EBS CSI Driver в EKS](https://docs.aws.amazon.com/eks/latest/userguide/ebs-csi.html)

~~~powershell
Set-Location lesson-8-9
terraform init "-backend-config=bucket=$env:TF_VAR_state_bucket_name"
terraform fmt -check -recursive
terraform validate
terraform plan
terraform apply
kubectl -n jenkins get pods,pvc,svc
kubectl -n argocd get pods,svc,applications
~~~

Для **приватного GitOps-репозиторію** зареєструйте його в Argo CD. Після входу через port-forward з кроку 5 відкрийте **Settings → Repositories → Connect Repo**, оберіть HTTPS, укажіть той самий URL і GitHub-обліковку з токеном лише для читання цього репозиторію. Argo CD зберігає ці дані в Kubernetes Secret. [Доступ Argo CD до приватних репозиторіїв](https://argo-cd.readthedocs.io/en/stable/user-guide/private-repositories/)

## 4. Перший Jenkins build

У новому вікні PowerShell відкрийте Jenkins через port-forward та увійдіть як `admin` із паролем, заданим у кроці 3.

~~~powershell
kubectl -n jenkins port-forward svc/jenkins 8080:8080
~~~

1. У **Manage Jenkins → Credentials** додайте **Username with password** з ID `gitops-writer`. Використайте GitHub-ім’я та токен з правом **Contents: Read and write** лише для GitOps-репозиторію. Правила його `main` мають дозволяти Jenkins прямий push.
2. Створіть завдання **Pipeline → Pipeline script from SCM → Git**. Укажіть URL основного репозиторію, **Branch Specifier** `*/lesson-8-9` і **Script Path** `Jenkinsfile`. Якщо основний репозиторій приватний, для цього checkout додайте окремий доступ на читання.
3. Натисніть **Build Now** й перевірте **Console Output**. Після першого build Jenkins автоматично перевірятиме зміни в гілці приблизно раз на п’ять хвилин. Git і Kaniko працюють у Kubernetes Agent, а завантаження в ECR використовує IAM-роль його ServiceAccount. [Git credentials у Jenkins](https://plugins.jenkins.io/git/) · [Kaniko](https://github.com/osscontainertools/kaniko)

Після build у GitOps-репозиторії відкрийте `main` і перевірте коміт Jenkins, який оновлює `image.tag`. Тег має збігатися з образом у ECR і образом у Deployment.

~~~powershell
$ecr = terraform output -raw ecr_repository_url
$ecrName = ($ecr -split '/', 2)[1]
aws ecr describe-images --repository-name $ecrName --region $env:TF_VAR_aws_region
kubectl -n lesson-8-9 get deployment django -o "jsonpath={.spec.template.spec.containers[0].image}"
~~~

## 5. Перевірити Argo CD і Django

У новому вікні виведіть початковий пароль Argo CD локально та відкрийте port-forward. Відкрийте `https://localhost:8443` і увійдіть як `admin`.

~~~powershell
$initialPassword = kubectl -n argocd get secret argocd-initial-admin-secret -o "jsonpath={.data.password}"
[Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($initialPassword))
kubectl -n argocd port-forward svc/argocd-server 8443:443
~~~

Після першого push Jenkins застосунок `django` має перейти в **Synced** і **Healthy**. До публікації першого образу tag `bootstrap` може показувати помилку завантаження образу. Після готовності Deployment Argo CD запускає міграції як Job `PostSync`. [Хуки Argo CD](https://argo-cd.readthedocs.io/en/stable/user-guide/resource_hooks/)

~~~powershell
kubectl -n argocd get application django
kubectl -n lesson-8-9 get svc,hpa,pods
kubectl -n lesson-8-9 rollout status deployment/django --timeout=5m
kubectl -n lesson-8-9 port-forward svc/django 8000:80
~~~

Відкрийте `http://localhost:8000`. Сторінка має показати повідомлення про підключення Django до PostgreSQL. PostgreSQL використовує навчальне тимчасове сховище. Публічний DNS балансувальника видно в `kubectl get svc`. Для HTTP через цей DNS додайте його до `config.DJANGO_ALLOWED_HOSTS` у GitOps-репозиторії та дочекайтеся синхронізації. Власний домен для перевірки через port-forward не потрібен.

## 6. Здача

Для повторюваної перевірки опублікуйте [гілку lesson-8-9](https://github.com/AlexDvor/my-microservice-project/tree/lesson-8-9), додайте до LMS архів `lesson-8-9_<ПІБ>.zip` і вкажіть URL GitOps-репозиторію. В архіві є початковий чарт, який копіюється у GitOps.

Після перевірки збережіть потрібні дані Jenkins, перевірте видалення його навчального PVC, потім приберіть ресурси цього уроку. Виконайте з `lesson-8-9`.

~~~powershell
helm uninstall jenkins -n jenkins --wait
kubectl -n jenkins get pvc
terraform plan -destroy
terraform destroy
~~~

Якщо PVC лишився після видалення Jenkins, видаліть його за іменем до видалення EBS CSI Driver. Argo CD видалить ресурси Django під час видалення Application. Ці команди використовують state уроку 8–9. VPC, EKS та ECR належать попереднім урокам.
