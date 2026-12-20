# Домашнє завдання — модуль Terraform для RDS та Aurora

Модуль [`modules/rds`](modules/rds) створює базу у приватних підмережах. Приклад у цьому каталозі бере VPC та підмережі зі state [уроку 5](../lesson-5/README.md) і зберігає власний state під ключем `lesson-db-module/terraform.tfstate`. Конфігурації EKS, ECR та CI/CD залишаються в каталогах попередніх уроків.

## Використання модуля

У цьому прикладі `var.vpc_id`, `var.private_subnet_ids` і `var.app_security_group_id` визначає проєкт, що викликає модуль. Потрібні принаймні дві приватні підмережі однієї VPC в різних Availability Zones. Ключі `allowed_security_groups` задають сталі назви клієнтів, а значення можуть надходити з інших ресурсів Terraform.

~~~hcl
module "rds" {
  source = "./modules/rds"

  identifier         = "django-db"
  vpc_id             = var.vpc_id
  private_subnet_ids = var.private_subnet_ids
  allowed_security_groups = {
    django = var.app_security_group_id
  }

  use_aurora     = false
  engine         = "postgres"
  engine_version = null
  instance_class = "db.t4g.medium"
  multi_az       = false
}
~~~

| Налаштування | Результат |
| --- | --- |
| `use_aurora = false`, `engine = "postgres"` | Один RDS PostgreSQL, порт 5432 |
| `use_aurora = false`, `engine = "mysql"` | Один RDS MySQL, порт 3306 |
| `use_aurora = true`, `engine = "postgres"` | Aurora PostgreSQL, кластер і writer |
| `use_aurora = true`, `engine = "mysql"` | Aurora MySQL, кластер і writer |

Для RDS `multi_az = true` додає резерв у другій зоні. Для Aurora це окремий reader у другій зоні. Для запису після перемикання Aurora використовуйте вихід `endpoint` кластера. Якщо змінюєте тип або сімейство двигуна на базі з даними, створіть окрему базу для міграції. Перемикач керує ресурсами в Terraform, а перенесення даних виконується окремо.

Задайте `engine_version` точною версією AWS для обраного режиму, щоб зафіксувати версію в конфігурації. Якщо значення `null`, модуль вибирає актуальну версію серед версій, які AWS позначає як стандартні для цього двигуна в регіоні. Зі зміною стандартної версії AWS наступний план може запропонувати оновлення. `instance_class` визначає клас RDS або кожного інстанса Aurora. Доступність комбінації класу й версії залежить від регіону. [Класи RDS](https://docs.aws.amazon.com/AmazonRDS/latest/UserGuide/Concepts.DBInstanceClass.Support.html) · [Класи Aurora](https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/Concepts.DBInstanceClass.SupportAurora.html)

## Змінні модуля

| Змінна | Тип | За замовчуванням | Призначення |
| --- | --- | --- | --- |
| `identifier` | `string` | обов’язкова | Унікальна назва бази та префікс спільних ресурсів |
| `vpc_id` | `string` | обов’язкова | VPC для Security Group бази |
| `private_subnet_ids` | `list(string)` | обов’язкова | Приватні підмережі однієї VPC у різних зонах |
| `allowed_security_groups` | `map(string)` | `{}` | Іменовані Security Group клієнтів. Порожня мапа закриває вхід |
| `use_aurora` | `bool` | `false` | Вибір між одним RDS-інстансом та Aurora |
| `engine` | `string` | `"postgres"` | `postgres` або `mysql` |
| `engine_version` | `string` | `null` | Версія двигуна у форматі AWS |
| `instance_class` | `string` | `"db.t4g.medium"` | Клас інстансів |
| `multi_az` | `bool` | `false` | Multi-AZ для RDS або reader для Aurora |
| `database_name` | `string` | `"appdb"` | Назва початкової бази |
| `master_username` | `string` | `"dbadmin"` | Ім’я адміністратора БД |
| `allocated_storage` | `number` | `20` | Сховище gp3 у GiB для RDS. Aurora керує сховищем кластера |
| `backup_retention_period` | `number` | `7` | Кількість днів зберігання автоматичних резервних копій |
| `max_connections` | `number` | `100` | Ліміт підключень для обох двигунів |
| `log_statement` | `string` | `"none"` | Рівень логування PostgreSQL. Доступні `none`, `ddl`, `mod`, `all` |
| `work_mem_kb` | `number` | `4096` | Параметр PostgreSQL `work_mem` у KiB |
| `deletion_protection` | `bool` | `true` | Захист від видалення |
| `skip_final_snapshot` | `bool` | `false` | Дозвіл видалити базу без фінального snapshot |
| `final_snapshot_identifier` | `string` | `null` | Ім’я фінального snapshot. Типово `<identifier>-final` |
| `tags` | `map(string)` | `{}` | Теги AWS |

Для звичайної RDS усі підтримувані параметри входять до DB Parameter Group. Для Aurora PostgreSQL `max_connections` задається на рівні інстанса, а `log_statement` і `work_mem` — на рівні кластера. MySQL отримує `max_connections`. Після зміни `max_connections` може знадобитися перезавантаження інстанса. [Параметри Aurora PostgreSQL](https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/AuroraPostgreSQL.Reference.ParameterGroups.html) · [Параметри Aurora MySQL](https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/AuroraMySQL.Reference.ParameterGroups.html)

## Запуск прикладу з мережею уроку 5

Потрібні Terraform 1.5+, налаштований AWS-профіль і вже створені VPC, бакет та таблиця блокувань з уроку 5. Команди нижче розраховані на PowerShell у корені проєкту. Підставте ім’я наявного бакета та AWS-профіль. Якщо змінюєте регіон, використовуйте регіон бакета та VPC уроку 5. Значення `terraform-locks` — ім’я таблиці з уроку 5.

~~~powershell
Set-Location lesson-db-module

$env:AWS_PROFILE = "your-aws-profile"
$env:TF_VAR_state_bucket_name = "your-existing-state-bucket"
$env:TF_VAR_aws_region = "us-west-2"

terraform init "-backend-config=bucket=$env:TF_VAR_state_bucket_name" "-backend-config=region=$env:TF_VAR_aws_region" "-backend-config=dynamodb_table=terraform-locks"
terraform fmt -check -recursive
terraform validate
terraform plan -out=database.tfplan
~~~

Перший план має показати один `aws_db_instance`, DB Subnet Group, Security Group і DB Parameter Group. Для перевірки альтернативного режиму на окремому state або до першого розгортання вкажіть `use_aurora`. З `multi_az = false` план Aurora має містити кластер та один writer.

~~~powershell
terraform plan -var='use_aurora=true' -var='engine=mysql' -out=aurora.tfplan
~~~

Інші змінні кореневого прикладу передаються через `terraform.tfvars` або `TF_VAR_*`. Корінь відкриває параметри `identifier` (типово `lesson-db`), `use_aurora`, `engine`, `engine_version`, `instance_class`, `multi_az`, `allowed_security_groups`, `deletion_protection` і `final_snapshot_identifier`. Для решти діють дефолти модуля. Параметр `state_bucket_name` обов’язковий. `aws_region` типово дорівнює `us-west-2`.

Після перегляду плану для фактичного розгортання застосуйте лише обраний файл, наприклад `terraform apply database.tfplan`. `terraform output` показує `endpoint`, `port`, `database_name`, `security_group_id`, `master_user_secret_arn` та `reader_endpoint`, якщо створено Aurora reader. AWS керує паролем адміністратора в Secrets Manager. Для підключення потрібен клієнт із дозволеною Security Group і мережевим доступом до VPC.

За замовчуванням база захищена від видалення і створить фінальний snapshot під час видалення. Якщо потрібно прибрати навчальну базу, спочатку окремо застосуйте `deletion_protection = false`, укажіть вільне ім’я для snapshot, якщо типове вже зайняте, та перегляньте план видалення. State мережі уроку 5 належить її власній конфігурації.

## Здача в LMS

Прикріпіть архів `lesson-db-module_<ПІБ>.zip` і подайте посилання на [гілку `lesson-db-module`](https://github.com/AlexDvor/my-microservice-project/tree/lesson-db-module) після її публікації.

