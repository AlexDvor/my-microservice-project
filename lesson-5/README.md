# Домашнє завдання з Terraform для AWS

Навчальна конфігурація для регіону `us-west-2`. Terraform зберігає спільний state в S3. DynamoDB блокує його під час операцій, які можуть змінити state.

## Структура

~~~text
lesson-5/
├── main.tf
├── backend.tf
├── variables.tf
├── outputs.tf
├── modules/
│   ├── s3-backend/
│   │   ├── s3.tf
│   │   ├── dynamodb.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   ├── vpc/
│   │   ├── vpc.tf
│   │   ├── routes.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   └── ecr/
│       ├── ecr.tf
│       ├── variables.tf
│       └── outputs.tf
└── README.md
~~~

- **`s3-backend`** створює S3 bucket із версіюванням, шифруванням SSE-S3 та блокуванням публічного доступу. Таблиця DynamoDB `terraform-locks` використовує рядковий ключ `LockID`.
- **`vpc`** створює три пари публічних і приватних підмереж у трьох Availability Zones. Публічні підмережі мають маршрут через Internet Gateway. Приватні підмережі використовують один NAT Gateway з Elastic IP у першій публічній підмережі. Якщо її зона стане недоступною, усі приватні підмережі втратять вихід в інтернет. [Документація AWS про NAT Gateway](https://docs.aws.amazon.com/vpc/latest/userguide/nat-gateway-basics.html)
- **`ecr`** створює приватний репозиторій `lesson-5-ecr` зі скануванням після push і політикою push/pull для заданої IAM-ролі. Для автентифікації цій ролі також потрібен дозвіл `ecr:GetAuthorizationToken` у її IAM-політиці. [Документація AWS про політики ECR](https://docs.aws.amazon.com/AmazonECR/latest/userguide/repository-policy-examples.html)

`main.tf` підключає три модулі, а `outputs.tf` показує URL S3 bucket і ECR, ім’я таблиці DynamoDB та ID мережі й підмереж.

## Перед запуском

Потрібні Terraform 1.13.x, налаштований профіль AWS з правами на керування ресурсами завдання і наявна IAM-роль для ECR. У прикладі роль перебуває в тому ж AWS-акаунті. Замініть значення нижче своїми. Ім’я S3 bucket має бути глобально унікальним. Цей порядок розрахований на перший запуск у навчальному акаунті, де ресурсів із заданими іменами ще немає.

Виконайте з кореня репозиторію у PowerShell.

~~~powershell
Set-Location lesson-5
$env:AWS_PROFILE = "lesson-5"
$env:TF_VAR_state_bucket_name = "replace-with-your-unique-bucket-name"
$env:TF_VAR_ecr_image_role_arn = "arn:aws:iam::123456789012:role/replace-with-your-role"
~~~

NAT Gateway і публічна IPv4-адреса можуть створювати витрати, поки ресурси існують. [Тарифи Amazon VPC](https://aws.amazon.com/vpc/pricing/)

## Перший запуск і перенесення state

S3 bucket і таблиця DynamoDB потрібні вже під час `terraform init` з віддаленим бекендом. Тому спочатку тимчасово вимкніть `backend.tf` і застосуйте лише модуль бекенду з локальним state. Перегляньте план перед підтвердженням. `-target` тут використовується для початкового створення бекенду. [Документація HashiCorp про S3 backend](https://developer.hashicorp.com/terraform/language/backend/s3)

~~~powershell
Rename-Item -LiteralPath backend.tf -NewName backend.tf.disabled
terraform init
terraform plan -target="module.s3_backend"
terraform apply -target="module.s3_backend"
~~~

Після першого ввімкнення S3 Versioning AWS рекомендує зачекати 15 хвилин до першого запису об’єкта. Потім поверніть `backend.tf`, передайте ту саму назву bucket і підтвердьте перенесення локального state до S3. [Документація AWS про S3 Versioning](https://docs.aws.amazon.com/AmazonS3/latest/userguide/versioning-workflows.html)

~~~powershell
Rename-Item -LiteralPath backend.tf.disabled -NewName backend.tf
terraform init -migrate-state "-backend-config=bucket=$env:TF_VAR_state_bucket_name"
terraform state list
~~~

У виводі `terraform state list` мають бути ресурси модуля `s3_backend`. `dynamodb_table` залишено за вимогою завдання. Terraform позначає цей спосіб блокування як застарілий. [Документація HashiCorp про блокування state](https://developer.hashicorp.com/terraform/language/backend/s3#state-locking)

## Розгортання й перевірка

Після перенесення state звичайний план має показати створення VPC та ECR і зберегти вже створені ресурси бекенду.

~~~powershell
terraform plan
terraform apply
terraform output
~~~

Для перевірки в AWS Console знайдіть файл `lesson-5/terraform.tfstate` у своєму S3 bucket. Перевірте маршрути шести підмереж і налаштування сканування та політику ECR. DynamoDB тримає блокування під час операцій Terraform, тому після успішного завершення активного lock може не бути.

## Видалення ресурсів

Щоб прибрати VPC та ECR і залишити state в S3, виконайте такі команди. Якщо в ECR є потрібні образи, збережіть їх перед очищенням репозиторію. AWS вимагає спорожнити репозиторій перед звичайним видаленням.

~~~powershell
terraform plan -destroy -target="module.vpc" -target="module.ecr"
terraform destroy -target="module.vpc" -target="module.ecr"
~~~

Для повного видалення спочатку переконайтеся, що VPC та ECR видалено і жодна інша конфігурація не використовує цей бакет або таблицю. Зупиніть інші запуски Terraform, зробіть захищену резервну копію state і перенесіть state назад у локальний бекенд.

~~~powershell
Rename-Item -LiteralPath backend.tf -NewName backend.tf.disabled
terraform init -migrate-state
terraform state list
~~~

Переконайтеся, що локальний state містить ресурси `s3_backend`. Після цього спорожніть bucket через AWS Console, включно з усіма версіями об’єктів і маркерами видалення. Далі перегляньте план і видаліть bucket та таблицю. Поверніть конфігурацію S3 до початкового імені.

~~~powershell
terraform plan -destroy
terraform destroy
Rename-Item -LiteralPath backend.tf.disabled -NewName backend.tf
~~~

Terraform state і локальні файли з налаштуваннями виключено з Git. Тримайте резервні копії state поза репозиторієм.
