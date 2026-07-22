# Курсовая работа на профессии "DevOps-инженер с нуля" `Котуков Евгений`

Отказоустойчивая инфраструктура сайта в Yandex Cloud

Проект реализует отказоустойчивую инфраструктуру сайта в Yandex Cloud с использованием Terraform и Ansible. В состав решения входят балансировка нагрузки, мониторинг, централизованный сбор логов, резервное копирование и bastion host

Исходное задание:
https://github.com/netology-code/fops-sysadm-diplom

## Архитектура

```mermaid
flowchart TB
    Internet((Internet))

    subgraph Public["Публичные подсети"]
        Bastion["Bastion host"]
        ALB["Application Load Balancer"]
        Grafana["Grafana"]
        Kibana["Kibana"]
    end

    subgraph Private["Приватные подсети"]
        Web1["Web 1 + exporters + Filebeat"]
        Web2["Web 2 + exporters + Filebeat"]
        Prometheus["Prometheus"]
        Elasticsearch["Elasticsearch"]
    end

    Internet --> ALB
    Internet --> Bastion
    Internet --> Grafana
    Internet --> Kibana

    ALB --> Web1
    ALB --> Web2

    Prometheus --> Web1
    Prometheus --> Web2
    Grafana --> Prometheus

    Web1 --> Elasticsearch
    Web2 --> Elasticsearch
    Kibana --> Elasticsearch

    Bastion -. SSH .-> Web1
    Bastion -. SSH .-> Web2
    Bastion -. SSH .-> Prometheus
    Bastion -. SSH .-> Elasticsearch
```

## Используемые версии компонентов

| Компонент | Версия или реализация |
|---|---|
| ОС виртуальных машин | Ubuntu 24.04 LTS |
| Terraform | 1.14.7 |
| Yandex Cloud Provider | 0.193.0 |
| Ansible Core | 2.16.3 |
| Nginx | Пакет Ubuntu |
| Node Exporter | 1.12.1 |
| Prometheus Nginx Log Exporter | 1.9.2 |
| Prometheus | 3.13.1 |
| Grafana OSS | 13.1.1 |
| Elasticsearch | 8.19.19 |
| Filebeat | 8.19.19 |
| Kibana | 8.19.19 |

## Виртуальные машины

Все виртуальные машины создаются прерываемыми и используют долю vCPU 20%.

| ВМ | Зона | Внутренний IP | Публичный IP | vCPU | RAM | Диск |
|---|---|---:|---:|---:|---:|---:|
| Bastion | ru-central1-a | 10.10.1.10 | 84.201.133.255 | 2 | 1 ГБ | 10 ГБ |
| Web 1 | ru-central1-a | 10.10.10.10 | — | 2 | 1 ГБ | 10 ГБ |
| Web 2 | ru-central1-d | 10.10.20.10 | — | 2 | 1 ГБ | 10 ГБ |
| Prometheus | ru-central1-a | 10.10.10.20 | — | 2 | 2 ГБ | 20 ГБ |
| Grafana | ru-central1-a | 10.10.1.20 | 51.250.65.189 | 2 | 1 ГБ | 10 ГБ |
| Elasticsearch | ru-central1-d | 10.10.20.20 | — | 2 | 4 ГБ | 30 ГБ |
| Kibana | ru-central1-d | 10.10.2.20 | 81.26.191.78 | 2 | 2 ГБ | 15 ГБ |

Application Load Balancer:

```
51.250.34.231
```

Актуальные адреса после развёртывания можно получить командой:

```bash
cd terraform
terraform output
```

## Сеть

Создаётся одна сеть VPC и четыре подсети

| Подсеть | Зона | CIDR | Назначение |
|---|---|---|---|
| public-a | ru-central1-a | 10.10.1.0/24 | Bastion и Grafana |
| public-d | ru-central1-d | 10.10.2.0/24 | Kibana |
| private-a | ru-central1-a | 10.10.10.0/24 | Web 1 и Prometheus |
| private-d | ru-central1-d | 10.10.20.0/24 | Web 2 и Elasticsearch |

Для доступа ВМ из закрытой сети в интернет используется NAT Gateway

Подключение к ВМ в закрытой сети выполняется через bastion с помощью SSH ProxyJump

Security Groups разрешают только необходимые соединения:

| Порт | Назначение |
|---:|---|
| 22 | SSH через bastion host |
| 80 | HTTP от Application Load Balancer к web-серверам |
| 30080 | Health checks Application Load Balancer |
| 9100 | Node Exporter |
| 4040 | Nginx Log Exporter |
| 9090 | Prometheus |
| 3000 | Grafana |
| 9200 | Elasticsearch из web-серверов и Kibana |
| 5601 | Kibana |

## Отказоустойчивый сайт

Две идентичные web-ВМ расположены в разных зонах доступности:

- `ru-central1-a`;
- `ru-central1-d`.

На обеих ВМ установлен Nginx и размещена одинаковая статическая страница.

Application Load Balancer включает:

- Target Group с двумя web-серверами;
- Backend Group;
- HTTP health check на `/`, порт `80`;
- HTTP Router;
- listener на порту `80`.

Проверка:

```bash
curl -v http://51.250.34.231/
```

## Мониторинг

На каждой web-ВМ установлены:

- Node Exporter;
- Prometheus Nginx Log Exporter.

Prometheus собирает:

- собственные метрики;
- системные метрики web-серверов на порту `9100`;
- метрики Nginx на порту `4040`.

Grafana использует Prometheus как источник данных.

Создан dashboard с метриками:

- CPU Utilization, Saturation и Errors;
- RAM Utilization, Saturation и Errors;
- диски;
- сеть;
- `http_response_count_total`;
- `http_response_size_bytes`.

Для соответствующих панелей настроены thresholds.

Доступ к Grafana:

```
http://51.250.65.189:3000
```

<img src = "img/fops-course-2.png" width = 80%>

Креды хранятся в зашифрованном Ansible Vault

## Централизованный сбор логов

На отдельной ВМ в закрытой сети развёрнут Elasticsearch

Filebeat установлен на обе web-ВМ и отправляет в Elasticsearch:

- `/var/log/nginx/access.log`;
- `/var/log/nginx/error.log`.

Для обработки логов используется модуль Filebeat `nginx`

В Kibana настроен Data View по индекс-паттерну `filebeat-*` и с выбранным time field = `@timestamp`

<img src = "img/fops-course-9.png" width = 80%>

Доступ к Kibana:

```
http://81.26.191.78:5601
```

<img src = "img/fops-course-3.png" width = 80%>

Для просмотра access-логов используется фильтр:

```text
event.dataset: "nginx.access"
```

## Резервное копирование

Terraform создаёт расписание снимков загрузочных дисков всех виртуальных машин

Параметры:

- периодичность: ежедневно
- время запуска: `01:00`
- срок хранения: 7 дней
- retention period: `168h`
- количество дисков: 7

## Структура репозитория

```
eugenie2@eugenie2-VirtualBox:~/fops-sysadm-diplom$ tree
.
├── ansible
│   ├── ansible.cfg
│   ├── files
│   │   └── packages
│   │       ├── elasticsearch-8.19.19-amd64.deb
│   │       ├── elasticsearch-8.19.19-amd64.deb.sha512
│   │       ├── filebeat-8.19.19-amd64.deb
│   │       ├── filebeat-8.19.19-amd64.deb.sha512
│   │       ├── kibana-8.19.19-amd64.deb
│   │       └── kibana-8.19.19-amd64.deb.sha512
│   ├── group_vars
│   │   └── all
│   │       ├── common.yml
│   │       └── elastic.yml
│   ├── host_vars
│   │   └── grafana
│   │       └── vault.yml
│   ├── inventory.ini
│   ├── playbooks
│   │   ├── elasticsearch.yml
│   │   ├── exporters.yml
│   │   ├── filebeat.yml
│   │   ├── grafana.yml
│   │   ├── kibana.yml
│   │   ├── prometheus.yml
│   │   ├── site.yml
│   │   └── web.yml
│   ├── roles
│   │   ├── elasticsearch
│   │   │   ├── handlers
│   │   │   │   └── main.yml
│   │   │   ├── tasks
│   │   │   │   └── main.yml
│   │   │   └── templates
│   │   │       ├── elasticsearch.yml.j2
│   │   │       └── heap.options.j2
│   │   ├── filebeat
│   │   │   ├── handlers
│   │   │   │   └── main.yml
│   │   │   ├── tasks
│   │   │   │   └── main.yml
│   │   │   └── templates
│   │   │       ├── filebeat.yml.j2
│   │   │       └── nginx.yml.j2
│   │   ├── grafana
│   │   │   ├── handlers
│   │   │   │   └── main.yml
│   │   │   ├── tasks
│   │   │   │   └── main.yml
│   │   │   └── templates
│   │   │       ├── dashboards-provider.yml.j2
│   │   │       ├── diploma-overview.json.j2
│   │   │       ├── grafana.ini.j2
│   │   │       └── prometheus-datasource.yml.j2
│   │   ├── kibana
│   │   │   ├── handlers
│   │   │   │   └── main.yml
│   │   │   ├── tasks
│   │   │   │   └── main.yml
│   │   │   └── templates
│   │   │       ├── kibana.yml.j2
│   │   │       └── override.conf.j2
│   │   ├── nginx
│   │   │   ├── files
│   │   │   │   └── index.html
│   │   │   ├── handlers
│   │   │   │   └── main.yml
│   │   │   ├── tasks
│   │   │   │   └── main.yml
│   │   │   └── templates
│   │   │       └── diploma.conf.j2
│   │   ├── nginx_log_exporter
│   │   │   ├── handlers
│   │   │   │   └── main.yml
│   │   │   ├── tasks
│   │   │   │   └── main.yml
│   │   │   └── templates
│   │   │       ├── prometheus-nginxlog-exporter.hcl.j2
│   │   │       └── prometheus-nginxlog-exporter.service.j2
│   │   ├── node_exporter
│   │   │   ├── handlers
│   │   │   │   └── main.yml
│   │   │   ├── tasks
│   │   │   │   └── main.yml
│   │   │   └── templates
│   │   │       └── node_exporter.service.j2
│   │   └── prometheus
│   │       ├── handlers
│   │       │   └── main.yml
│   │       ├── tasks
│   │       │   └── main.yml
│   │       └── templates
│   │           ├── prometheus.service.j2
│   │           └── prometheus.yml.j2
│   └── templates
├── docs
│   └── screenshots
├── img
│   ├── fops-course-1.png
│   ├── fops-course-2.png
│   ├── fops-course-3.png
│   ├── fops-course-4.png
│   ├── fops-course-5.png
│   ├── fops-course-6.png
│   ├── fops-course-7.png
│   └── fops-course-8.png
├── README.md
└── terraform
    ├── alb-fix.tfplan
    ├── alb.tf
    ├── alb.tfplan
    ├── cloud-init.yml
    ├── inventory-group-fix.tfplan
    ├── inventory-rename.tfplan
    ├── inventory.tf
    ├── inventory.tfplan
    ├── kibana-static.tfplan
    ├── networks.tf
    ├── network.tfplan
    ├── outputs.tf
    ├── providers.tf
    ├── security-groups.tf
    ├── security-groups.tfplan
    ├── snapshots.tf
    ├── snapshots.tfplan
    ├── templates
    │   └── inventory.tftpl
    ├── terraform.tfstate
    ├── terraform.tfstate.backup
    ├── terraform.tfvars
    ├── terraform.tfvars.example
    ├── variables.tf
    ├── vms-fix.tfplan
    ├── vms.tf
    └── vms.tfplan

49 directories, 87 files
```

Файл `ansible/inventory.ini` генерируется Terraform и не хранится в Git

deb-пакеты Elastic Stack также не хранятся в репозитории из-за большого размера

## Предварительные требования

На управляющей машине должны быть установлены:

- Terraform
- Ansible
- Git
- SSH-клиент

Также необходимы:

- аккаунт и каталог Yandex Cloud
- сервисный аккаунт Yandex Cloud
- авторизованный ключ сервисного аккаунта
- публичный SSH-ключ

Ключ сервисного аккаунта ожидается по пути:

```
~/.authorized_key.json
```

## Подготовка Terraform

Создать рабочий файл переменных:

```bash
cp terraform/terraform.tfvars.example terraform/terraform.tfvars
```

Заполнить:

```hcl
cloud_id  = "..."
folder_id = "..."

ssh_public_key_path = "/home/username/.ssh/id_ed25519.pub"
```

Инициализация:

```bash
cd terraform
terraform init
terraform fmt -check -recursive
terraform validate
```

Создание инфраструктуры:

```bash
terraform plan -out=diploma.tfplan
terraform apply diploma.tfplan
```

После применения Terraform автоматически создаёт Ansible inventory

## Подготовка пакетов Elastic Stack

Из-за ограничения доступа к Elastic CDN со стороны облачных ВМ пакеты предварительно скачиваются на управляющую машину:

```text
ansible/files/packages/
```

Необходимые пакеты:

```text
elasticsearch-8.19.19-amd64.deb
filebeat-8.19.19-amd64.deb
kibana-8.19.19-amd64.deb
```

Перед использованием проверяются опубликованные SHA-512 checksums

Пакеты не добавляются в Git

## Запуск Ansible

Проверка inventory:

```bash
cd ansible
ansible-inventory --graph
ansible all -m ping
```

Полное конфигурирование инфраструктуры:

```bash
ansible-playbook playbooks/site.yml --ask-vault-pass
```

Идемпотентность проверяем повторным запуском того же плейбука

## Проверка результата

Сайт:

```bash
curl -v http://51.250.34.231/
```

Так же вбиваем в адресную строку браузера:

<img src = "img/fops-course-8.png" width = 80%>

Для проверки Prometheus (а он доступен только из внутренней сети) подключаюсь в отдельной сессии терминала:

```
ssh -J "ekotukov@${BASTION_IP}" \
  -L 9090:127.0.0.1:9090 \
  ekotukov@10.10.10.20
```

И не закрывая ее можно открывать локально UI Прометея:

```
http://localhost:9090/targets
```

<img src = "img/fops-course-4.png" width = 80%>

Так же проверяю, что метрики в целом поступают:

<img src = "img/fops-course-5.png" width = 80%>

Состояние Elasticsearch:

```bash
ansible elasticsearch -b -m uri -a \
  'url=http://127.0.0.1:9200/_cluster/health return_content=true'
```

Получаю ответ:

```
eugenie2@eugenie2-VirtualBox:~/fops-sysadm-diplom/ansible$ ansible elasticsearch -b -m uri -a \
  'url=http://127.0.0.1:9200/_cluster/health return_content=true'
elasticsearch | SUCCESS => {
    "changed": false,
    "content": "{\"cluster_name\":\"ekotukov-fops-diplom\",\"status\":\"green\",\"timed_out\":false,\"number_of_nodes\":1,\"number_of_data_nodes\":1,\"active_primary_shards\":38,\"active_shards\":38,\"relocating_shards\":0,\"initializing_shards\":0,\"unassigned_shards\":0,\"unassigned_primary_shards\":0,\"delayed_unassigned_shards\":0,\"number_of_pending_tasks\":0,\"number_of_in_flight_fetch\":0,\"task_max_waiting_in_queue_millis\":0,\"active_shards_percent_as_number\":100.0}",
    "content_length": "428",
    "content_type": "application/json",
    "cookies": {},
    "cookies_string": "",
    "elapsed": 0,
    "json": {
        "active_primary_shards": 38,
        "active_shards": 38,
        "active_shards_percent_as_number": 100.0,
        "cluster_name": "ekotukov-fops-diplom",
        "delayed_unassigned_shards": 0,
        "initializing_shards": 0,
        "number_of_data_nodes": 1,
        "number_of_in_flight_fetch": 0,
        "number_of_nodes": 1,
        "number_of_pending_tasks": 0,
        "relocating_shards": 0,
        "status": "green",
        "task_max_waiting_in_queue_millis": 0,
        "timed_out": false,
        "unassigned_primary_shards": 0,
        "unassigned_shards": 0
    },
    "msg": "OK (428 bytes)",
    "redirected": false,
    "status": 200,
    "url": "http://127.0.0.1:9200/_cluster/health",
    "x_elastic_product": "Elasticsearch"
}
```

Количество документов Filebeat:

```bash
ansible elasticsearch -b -m uri -a \
  'url=http://127.0.0.1:9200/filebeat-*/_count return_content=true'
```

Получаю ответ:

```
eugenie2@eugenie2-VirtualBox:~/fops-sysadm-diplom/ansible$ ansible elasticsearch -b -m uri -a \
  'url=http://127.0.0.1:9200/filebeat-*/_count return_content=true'
elasticsearch | SUCCESS => {
    "changed": false,
    "content": "{\"count\":31899,\"_shards\":{\"total\":1,\"successful\":1,\"skipped\":0,\"failed\":0}}",
    "content_length": "75",
    "content_type": "application/json",
    "cookies": {},
    "cookies_string": "",
    "elapsed": 0,
    "json": {
        "_shards": {
            "failed": 0,
            "skipped": 0,
            "successful": 1,
            "total": 1
        },
        "count": 31899
    },
    "msg": "OK (75 bytes)",
    "redirected": false,
    "status": 200,
    "url": "http://127.0.0.1:9200/filebeat-*/_count",
    "x_elastic_product": "Elasticsearch"
}
```

## Какие решения принимались на этапе содания курсовой работы

### Прерываемые ВМ

Все ВМ создаются прерываемыми с долей vCPU 20% для снижения стоимости учебного стенда

### Порядок создания инфраструктуры и особенности настройки публичного доступа

Порядок написания terraform плейбуков:
Начинал с providers.tf и определения переменных в variables.tf \
Затем задал terraform.tfvars и приступил к написанию плейбуков: \
Далее создал сетевую основу в networks.tf (и тут уже на каждом этапе сохранял вывод terraform plan в формате, например, -out=network.tfplan) \
Затем поднимал из этого файла:

```
terraform apply network.tfplan
```

Затем перешел к security-groups.tf (так же -out=<имя плейбука>.tfplan и terraform apply <имя плейбука>.tfplan) \
После чего заранее задал cloud-init.yml и уже потом приступил к vms.tf

#### Вот тут я столкнулся с проблемой:
Заранее я определял публичные адреса как статичные, но больше двух стабильно не поднималось, остальные возвращали ошибку \
Почитав в инете, нашел, что стандартная квота = 2 статичным публичным ip, после чего через саппорт запросил еще один и все поднялось, \
правда пришлось обновить terraform state командой `terraform apply -refresh-only`

<img src = "img/fops-course-6.png" width = 80%>

Затем создал outputs.tf, чтобы затем переиспользовать полученные после раскатки инфраструктуры данные

После чего проверял доступность Bastion:

```
BASTION_IP=$(terraform output -raw bastion_public_ip)

ssh \
  -i "$HOME/.ssh/id_ed25519" \
  -o StrictHostKeyChecking=accept-new \
  "ekotukov@${BASTION_IP}"
```

И доступность через него уже ВМ-ок в закрытой сети:

```
BASTION_IP=$(terraform output -raw bastion_public_ip)

ssh \
  -i "$HOME/.ssh/id_ed25519" \
  -o StrictHostKeyChecking=accept-new \
  -o "ProxyCommand=ssh -i $HOME/.ssh/id_ed25519 -W %h:%p ekotukov@${BASTION_IP}" \
  ekotukov@10.10.10.10
```

Напоминаю, что после полной раскатки инфры публичные адреса будут назначены только:

- bastion host
- Grafana
- Kibana
- Application Load Balancer (вот тут еще словлю ошибку далее)

Web-серверы, Prometheus и Elasticsearch размещены в приватных подсетях

Затем перешел к балансировщику alb.tf, и вот тут снова оказался нужен еще один именно статичный публичный IP, за которым я побежал в саппорт

После повышения квоты все прекрасно поднялось:

<img src = "img/fops-course-7.png" width = 80%>

<img src = "img/fops-course-10.png" width = 80%>

Ну и добил плейбуком snapshots.tf, плюсом добавив в конце outputs.tf еще одну запись:
```
output "snapshot_schedule_id" {
  description = "ID of the daily snapshot schedule"
  value       = yandex_compute_snapshot_schedule.daily.id
}
```

Оставалось подготовить inventory для Ansible, поэтому сначала был создан templates/inventory.tftpl, а на его основе inventory.tf \
генерит `../ansible/inventory.ini`

Разбирать детально плейбуки Ansible смысла не вижу, писались роли, каждую дергал своим компонентным плейбуком, отлаживал, \
И в конце объединил их все в один, повторно проверив на идемпотентность:

<img src = "img/fops-course-1.png" width = 80%>

### Elasticsearch Security

Встроенная авторизация Elasticsearch отключена. Порт `9200` не торчит во внешнюю сеть и доступен только web-серверам и Kibana через Security Groups

### Локальная доставка Elastic-stack пакетов

Elastic CDN возвращал 403 ошибку с облачных ВМ, поэтому официальные пакеты скачиваются на управляющую машину (моя локально поднятая ВМ), проверяются по SHA-512 и доставляются Ansible
