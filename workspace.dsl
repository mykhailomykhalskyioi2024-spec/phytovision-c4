workspace "PhytoVision" "Модель C4 системи відстеження стану посівів теплиці за мультиспектральними камерами (ЛР № 8)" {
 
  !identifiers flat
  !impliedRelationships false
 
  model {
    // Особи - основні актори ЛР № 6
    agronomist = person "Агроном" "Аналізує стан посівів і задає пороги"
    manager = person "Керівник господарства" "Отримує звіти про стан посівів"
    technician = person "Технік" "Стежить за працездатністю камер"
    itAdmin = person "ІТ-адміністратор" "Веде реєстр ділянок і камер"
    operator = person "Оператор теплиці" "Реагує на відхилення на ділянках"
 
    // Зовнішні системи - другорядні актори ЛР № 6
    authService = softwareSystem "Корпоративна служба автентифікації" "Перевіряє логін і пароль працівників (ES-04)" "External"
    notifyService = softwareSystem "Сервіс сповіщень" "Доставляє повідомлення email, SMS, месенджером (ES-03)" "External"
 
    phyto = softwareSystem "PhytoVision" "Відстежує стан посівів теплиці за мультиспектральними знімками: обчислює NDVI і GNDVI, виявляє відхилення, сповіщає персонал і веде облік вжитих заходів" {
      web = container "Веб-застосунок" "Карта теплиці, історія індексів, реєстрація заходів, звіти, стан камер, реєстр ділянок" "TypeScript, React (SPA)" "Browser"
      gateway = container "Шлюз збору даних" "За розкладом сеансів знімає ділянки камерами, читає мікроклімат контролера, передає дані на сервер" "Python 3.12 (служба)"
      server = container "Сервер PhytoVision" "REST API для веб-застосунку й шлюзу, цикл моніторингу ділянок, реєстрація заходів, автентифікація й авторизація" "Python 3.12, FastAPI (модульний моноліт)" {
        group "Шар представлення" {
          authModule = component "Модуль автентифікації" "Вхід (UC-01), перевірка токена й ролі (QR-04, QR-05)" "FastAPI dependency, PyJWT"
          deviationCtl = component "Контролер відхилень і заходів" "Відхилення й реєстрація заходів (UC-06, UC-07)" "FastAPI router"
          viewCtl = component "Контролер перегляду й звітів" "Карта, історія, звіти, камери, реєстр (UC-02, UC-03, UC-08...UC-11)" "FastAPI router"
          ingestCtl = component "Контролер приймання даних" "Приймає знімки й виміри від шлюзу (FR-03)" "FastAPI router"
          scheduler = component "Планувальник сеансів" "Запускає цикл моніторингу ділянок після сеансу (UC-04)" "APScheduler"
        }
        group "Шар застосунку й домену" {
          deviationMgr = component "Керування відхиленнями" "Відкриття відхилення, реєстрація заходу (UC-07)" "Python-модуль"
          viewSvc = component "Сервіс перегляду й звітів" "Дані карти, історії, звітів і реєстру" "Python-модуль"
          ingestSvc = component "Сервіс приймання даних" "Перевіряє знімок, зберігає знімок і виміри (FR-03)" "Python-модуль"
          monitoringMgr = component "Керування моніторингом" "Цикл ділянки: знімок, індекси, оцінка, сповіщення (UC-04)" "Python-модуль"
          indexSvc = component "Сервіс індексів" "NDVI і GNDVI; формули - стратегії (QR-07)" "Python, NumPy"
          evalSvc = component "Сервіс оцінки відхилень" "Пороги, стійкість, критичність, закриття відхилень (UC-05)" "Python-модуль"
        }
        group "Шар інфраструктури" {
          authAdapter = component "Адаптер автентифікації" "Перевіряє облікові дані в ES-04 (патерн Adapter)" "Python, ldap3"
          repositories = component "Репозиторії MySQL" "Реалізують ІРепозиторійЗнімків, ІРепозиторійВідхилень, ІРепозиторійПерсоналу та репозиторії реєстру (патерн Repository)" "SQLAlchemy 2"
          imageFiles = component "Сховище файлів знімків" "Реалізує ІСховищеФайлівЗнімків: запис і читання файлів" "Python, pathlib"
          notifyAdapter = component "Адаптер сповіщень" "Реалізує ІСповіщення: публікує повідомлення в чергу (патерн Adapter)" "Python, pika"
        }
      }
      database = container "База даних phytovision" "13 таблиць ЛР № 4: ділянки, камери, пороги, знімки, індекси, мікроклімат, відхилення, заходи, користувачі" "MySQL 8" "Database"
      imageStore = container "Сховище знімків" "Файли мультиспектральних знімків (канали G, R, RE, NIR)" "Файлова система, том Docker" "Database"
      queue = container "Черга сповіщень" "Повідомлення про відхилення до доставки" "RabbitMQ 3" "Queue"
      worker = container "Обробник сповіщень" "Доставляє повідомлення з повторними спробами" "Python 3.12 (фоновий процес)"
    }
 
    // Рівень 1 - системний контекст (без технологій)
    agronomist -> phyto "Аналізує стан посівів, налаштовує пороги"
    manager -> phyto "Формує звіти про стан посівів"
    technician -> phyto "Контролює стан камер"
    itAdmin -> phyto "Реєструє ділянки й камери"
    operator -> phyto "Переглядає карту, реєструє вжиті заходи"
    phyto -> authService "Перевіряє облікові дані користувачів"
    phyto -> notifyService "Надсилає сповіщення про відхилення"
    notifyService -> agronomist "Доставляє сповіщення"
    notifyService -> operator "Доставляє сповіщення"
 
    // Рівень 2 - контейнери
    agronomist -> web "Аналізує стан, налаштовує пороги" "HTTPS"
    manager -> web "Формує звіти" "HTTPS"
    technician -> web "Переглядає стан камер" "HTTPS"
    itAdmin -> web "Реєструє ділянки й камери" "HTTPS"
    operator -> web "Переглядає карту, реєструє заходи" "HTTPS"
    web -> server "Викликає REST API з токеном" "JSON/HTTPS"
    gateway -> server "Передає знімки й виміри мікроклімату" "JSON/HTTPS"
    server -> authService "Перевіряє логін і пароль" "LDAPS"
    server -> database "Читає й записує дані" "SQL/TCP"
    server -> imageStore "Зберігає й читає файли знімків" "Файловий ввід-вивід"
    server -> queue "Публікує повідомлення про відхилення" "AMQP" "Async"
    worker -> queue "Отримує повідомлення" "AMQP" "Async"
    worker -> notifyService "Надсилає сповіщення" "JSON/HTTPS"
 
    // Рівень 3 - компоненти Сервера PhytoVision
    web -> authModule "Надсилає запити з токеном" "JSON/HTTPS"
    gateway -> ingestCtl "Передає знімки й виміри" "JSON/HTTPS"
    authModule -> deviationCtl "Передає запит"
    authModule -> viewCtl "Передає запит"
    authModule -> authAdapter "Перевіряє облікові дані"
    deviationCtl -> deviationMgr "Викликає"
    viewCtl -> viewSvc "Викликає"
    ingestCtl -> ingestSvc "Викликає"
    scheduler -> monitoringMgr "Запускає цикл"
    monitoringMgr -> indexSvc "Обчислює індекси"
    monitoringMgr -> evalSvc "Оцінює відхилення"
    monitoringMgr -> repositories "Читає знімок, шукає отримувачів"
    monitoringMgr -> notifyAdapter "Передає сповіщення" "" "Async"
    deviationMgr -> repositories "Читає й зберігає відхилення із заходом"
    viewSvc -> repositories "Читає дані"
    ingestSvc -> repositories "Зберігає знімок і виміри"
    evalSvc -> repositories "Читає пороги, зберігає відхилення"
    repositories -> imageFiles "Читає й записує файли"
    repositories -> database "Читає й записує дані" "SQL/TCP"
    imageFiles -> imageStore "Записує й читає файли" "Файловий ввід-вивід"
    notifyAdapter -> queue "Публікує повідомлення" "AMQP" "Async"
    authAdapter -> authService "Перевіряє логін і пароль" "LDAPS"
 
    // Розгортання
    prod = deploymentEnvironment "Production" {
      deploymentNode "Пристрій користувача" "" "ПК або смартфон, веб-браузер" {
        webInst = containerInstance web
      }
      deploymentNode "Теплиця" "" "Локальна мережа теплиці" {
        deploymentNode "Промисловий міні-ПК" "" "Ubuntu Server 24.04, Docker" {
          gatewayInst = containerInstance gateway
        }
        cameras = infrastructureNode "Мультиспектральні камери" "Знімають ділянки в каналах G, R, RE, NIR" "Обладнання теплиці"
        climate = infrastructureNode "Контролер клімату" "Температура, вологість повітря, освітленість" "Обладнання теплиці"
      }
      deploymentNode "Серверна господарства" "" "Локальна мережа господарства" {
        deploymentNode "Сервер застосунків" "" "Ubuntu Server 24.04 LTS, Docker Engine" {
          proxy = infrastructureNode "Зворотний проксі" "TLS, статичні файли SPA, маршрутизація /api" "nginx"
          serverInst = containerInstance server
          queueInst = containerInstance queue
          workerInst = containerInstance worker
          imageStoreInst = containerInstance imageStore
        }
        deploymentNode "Сервер бази даних" "" "Ubuntu Server 24.04 LTS" {
          deploymentNode "СКБД" "" "MySQL 8 Community Server" {
            databaseInst = containerInstance database
          }
        }
      }
    }
 
    webInst -> proxy "Завантажує SPA, надсилає запити до API" "HTTPS, порт 443"
    gatewayInst -> proxy "Передає знімки й виміри" "HTTPS, порт 443"
    proxy -> serverInst "Передає запити до API" "HTTP, порт 8000"
    gatewayInst -> cameras "Отримує знімки" "Ethernet, API камери"
    gatewayInst -> climate "Читає виміри" "Modbus TCP"
  }
 
  views {
    systemContext phyto "Context" "Діаграма системного контексту" {
      include *
      autoLayout tb
    }
 
    container phyto "Containers" "Діаграма контейнерів" {
      include *
      // зв'язки показано на діаграмі контексту
      exclude relationship==notifyService->agronomist
      exclude relationship==notifyService->operator
      autoLayout tb
    }
 
    component server "Components" "Діаграма компонентів контейнера Сервер PhytoVision" {
      include *
      autoLayout tb
    }
 
    dynamic phyto "UC04" "Динамічна діаграма UC-04 «Отримати результати моніторингу»" {
      gateway -> server "Передає знімок ділянки й виміри мікроклімату"
      server -> imageStore "Зберігає файл знімка"
      server -> database "Зберігає метадані знімка й виміри"
      server -> database "Читає останній знімок ділянки"
      server -> imageStore "Читає канали знімка"
      server -> database "Зберігає значення NDVI і GNDVI"
      server -> database "Читає пороги й мікроклімат, реєструє відхилення"
      server -> database "Шукає отримувачів сповіщення"
      server -> queue "Публікує повідомлення про відхилення"
      worker -> queue "Отримує повідомлення"
      worker -> notifyService "Надсилає сповіщення"
      notifyService -> operator "Доставляє сповіщення"
      notifyService -> agronomist "Доставляє сповіщення"
      autoLayout lr
    }
 
    deployment phyto prod "Deployment" "Діаграма розгортання, середовище Production" {
      include *
      // запити браузера й шлюзу проходять через зворотний проксі
      exclude relationship==webInst->serverInst
      exclude relationship==gatewayInst->serverInst
      autoLayout lr
    }
 
    styles {
      element "Element" {
        color #ffffff
      }
      element "Person" {
        shape Person
        background #08427b
      }
      element "Software System" {
        background #438dd5
      }
      element "External" {
        background #8b8b8b
      }
      element "Container" {
        background #438dd5
      }
      element "Browser" {
        shape WebBrowser
      }
      element "Database" {
        shape Cylinder
      }
      element "Queue" {
        shape Pipe
      }
      element "Component" {
        background #b7d6f4
        color #000000
      }
      element "Infrastructure Node" {
        background #e5e5e5
        color #000000
      }
      relationship "Relationship" {
        style dashed
      }
      relationship "Async" {
        style dotted
      }
    }
  }
 
}
