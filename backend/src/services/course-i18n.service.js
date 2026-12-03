const { Idioma } = require('../models');

const supportedLanguages = new Set(['es', 'en', 'fr', 'pt']);

const localTranslations = {
  'Fundamentos de Desarrollo Web Full-Stack': {
    es: 'Fundamentos de Desarrollo Web Full-Stack',
    en: 'Full-Stack Web Development Fundamentals',
    fr: 'Fondamentaux du développement web full-stack',
    pt: 'Fundamentos de desenvolvimento web full-stack'
  },
  'Construye aplicaciones web desde la interfaz hasta la API.': {
    es: 'Construye aplicaciones web desde la interfaz hasta la API.',
    en: 'Build web applications from the user interface to the API.',
    fr: "Créez des applications web, de l'interface utilisateur à l'API.",
    pt: 'Crie aplicações web, da interface do usuário à API.'
  },
  'Diseñar interfaces, crear APIs y comprender persistencia relacional.': {
    es: 'Diseñar interfaces, crear APIs y comprender persistencia relacional.',
    en: 'Design interfaces, build APIs, and understand relational persistence.',
    fr: 'Concevoir des interfaces, créer des API et comprendre la persistance relationnelle.',
    pt: 'Projetar interfaces, criar APIs e compreender a persistência relacional.'
  },
  'Analítica de Datos Aplicada': {
    es: 'Analítica de Datos Aplicada',
    en: 'Applied Data Analytics',
    fr: 'Analyse de données appliquée',
    pt: 'Análise de dados aplicada'
  },
  'Transforma datos en métricas útiles para la toma de decisiones.': {
    es: 'Transforma datos en métricas útiles para la toma de decisiones.',
    en: 'Turn data into useful metrics for decision-making.',
    fr: 'Transformez les données en indicateurs utiles à la prise de décision.',
    pt: 'Transforme dados em métricas úteis para a tomada de decisões.'
  },
  'Preparar datos, interpretar indicadores y comunicar resultados.': {
    es: 'Preparar datos, interpretar indicadores y comunicar resultados.',
    en: 'Prepare data, interpret metrics, and communicate results.',
    fr: 'Préparer les données, interpréter les indicateurs et communiquer les résultats.',
    pt: 'Preparar dados, interpretar indicadores e comunicar resultados.'
  },
  'Arquitectura Segura en la Nube': {
    es: 'Arquitectura Segura en la Nube',
    en: 'Secure Cloud Architecture',
    fr: 'Architecture cloud sécurisée',
    pt: 'Arquitetura segura na nuvem'
  },
  'Aplica controles básicos de seguridad en sistemas cloud.': {
    es: 'Aplica controles básicos de seguridad en sistemas cloud.',
    en: 'Apply fundamental security controls to cloud systems.',
    fr: 'Appliquez les contrôles de sécurité essentiels aux systèmes cloud.',
    pt: 'Aplique controles básicos de segurança a sistemas em nuvem.'
  },
  'Modelar amenazas, configurar controles y evaluar riesgos comunes.': {
    es: 'Modelar amenazas, configurar controles y evaluar riesgos comunes.',
    en: 'Model threats, configure controls, and assess common risks.',
    fr: 'Modéliser les menaces, configurer les contrôles et évaluer les risques courants.',
    pt: 'Modelar ameaças, configurar controles e avaliar riscos comuns.'
  },
  Básico: { es: 'Básico', en: 'Beginner', fr: 'Débutant', pt: 'Básico' },
  Intermedio: { es: 'Intermedio', en: 'Intermediate', fr: 'Intermédiaire', pt: 'Intermediário' },
  Avanzado: { es: 'Avanzado', en: 'Advanced', fr: 'Avancé', pt: 'Avançado' },
  'Conceptos esenciales': {
    es: 'Conceptos esenciales',
    en: 'Essential concepts',
    fr: 'Concepts essentiels',
    pt: 'Conceitos essenciais'
  },
  'Aplicación práctica': {
    es: 'Aplicación práctica',
    en: 'Practical application',
    fr: 'Mise en pratique',
    pt: 'Aplicação prática'
  },
  'Conceptos y herramientas fundamentales del curso.': {
    es: 'Conceptos y herramientas fundamentales del curso.',
    en: 'Core concepts and tools for this course.',
    fr: 'Concepts et outils fondamentaux du cours.',
    pt: 'Conceitos e ferramentas fundamentais do curso.'
  },
  'Ejercicios prácticos y consolidación de competencias.': {
    es: 'Ejercicios prácticos y consolidación de competencias.',
    en: 'Hands-on exercises to strengthen your skills.',
    fr: 'Exercices pratiques pour consolider vos compétences.',
    pt: 'Exercícios práticos para consolidar suas habilidades.'
  },
  'Actividad 1.1: Práctica guiada': {
    es: 'Actividad 1.1: Práctica guiada',
    en: 'Activity 1.1: Guided practice',
    fr: 'Activité 1.1 : Exercice guidé',
    pt: 'Atividade 1.1: Prática guiada'
  },
  'Actividad 1.2: Entrega aplicada': {
    es: 'Actividad 1.2: Entrega aplicada',
    en: 'Activity 1.2: Applied assignment',
    fr: 'Activité 1.2 : Travail pratique',
    pt: 'Atividade 1.2: Trabalho aplicado'
  },
  'Actividad 2.1: Práctica guiada': {
    es: 'Actividad 2.1: Práctica guiada',
    en: 'Activity 2.1: Guided practice',
    fr: 'Activité 2.1 : Exercice guidé',
    pt: 'Atividade 2.1: Prática guiada'
  },
  'Actividad 2.2: Entrega aplicada': {
    es: 'Actividad 2.2: Entrega aplicada',
    en: 'Activity 2.2: Applied assignment',
    fr: 'Activité 2.2 : Travail pratique',
    pt: 'Atividade 2.2: Trabalho aplicado'
  },
  'Construye una página de presentación con encabezado, navegación, sección de características y formulario. Usa HTML semántico y CSS adaptable, y explica qué ajustes permiten que el diseño funcione en móvil.': {
    es: 'Construye una página de presentación con encabezado, navegación, sección de características y formulario. Usa HTML semántico y CSS adaptable, y explica qué ajustes permiten que el diseño funcione en móvil.',
    en: 'Build a landing page with a header, navigation, feature section, and form. Use semantic HTML and responsive CSS, then explain how your layout adapts to mobile.',
    fr: 'Créez une page de présentation avec en-tête, navigation, fonctionnalités et formulaire. Utilisez HTML sémantique et CSS adaptatif, puis expliquez son adaptation au mobile.',
    pt: 'Crie uma página de apresentação com cabeçalho, navegação, recursos e formulário. Use HTML semântico e CSS responsivo e explique a adaptação para dispositivos móveis.'
  },
  'Añade interactividad a la página: escucha el envío del formulario, valida sus campos y muestra mensajes de estado modificando el DOM. Describe cómo probar los casos válido e inválido.': {
    es: 'Añade interactividad a la página: escucha el envío del formulario, valida sus campos y muestra mensajes de estado modificando el DOM. Describe cómo probar los casos válido e inválido.',
    en: 'Add interactivity: handle form submission, validate its fields, and show status messages by updating the DOM. Explain how you test valid and invalid input.',
    fr: 'Ajoutez de l’interactivité : gérez l’envoi du formulaire, validez ses champs et affichez des messages en modifiant le DOM. Expliquez les tests des cas valides et invalides.',
    pt: 'Adicione interatividade: trate o envio do formulário, valide os campos e mostre mensagens atualizando o DOM. Explique como testar entradas válidas e inválidas.'
  },
  'Diseña una API REST para administrar cursos. Define rutas para consultar, crear, actualizar y eliminar registros, elige códigos HTTP apropiados y describe cómo validar cada solicitud.': {
    es: 'Diseña una API REST para administrar cursos. Define rutas para consultar, crear, actualizar y eliminar registros, elige códigos HTTP apropiados y describe cómo validar cada solicitud.',
    en: 'Design a REST API for course management. Define routes to read, create, update, and delete records, choose suitable HTTP status codes, and describe request validation.',
    fr: 'Concevez une API REST de gestion des cours. Définissez les routes de lecture, création, modification et suppression, choisissez les codes HTTP et décrivez la validation.',
    pt: 'Projete uma API REST para gerenciar cursos. Defina rotas para consultar, criar, atualizar e excluir registros, escolha códigos HTTP e descreva a validação.'
  },
  'Conecta la API a PostgreSQL: define una tabla para cursos, implementa operaciones CRUD con consultas parametrizadas y explica cómo responder cuando no se encuentra un registro.': {
    es: 'Conecta la API a PostgreSQL: define una tabla para cursos, implementa operaciones CRUD con consultas parametrizadas y explica cómo responder cuando no se encuentra un registro.',
    en: 'Connect the API to PostgreSQL: define a courses table, implement CRUD with parameterized queries, and explain how to respond when a record is not found.',
    fr: 'Connectez l’API à PostgreSQL : créez une table de cours, implémentez le CRUD avec des requêtes paramétrées et gérez les enregistrements introuvables.',
    pt: 'Conecte a API ao PostgreSQL: defina uma tabela de cursos, implemente CRUD com consultas parametrizadas e explique como tratar registros não encontrados.'
  },
  'Consulta un conjunto de ventas con SQL. Calcula ingresos por región y mes usando filtros, agrupaciones y uniones; identifica la región con mayor facturación y justifica el resultado con la consulta.': {
    es: 'Consulta un conjunto de ventas con SQL. Calcula ingresos por región y mes usando filtros, agrupaciones y uniones; identifica la región con mayor facturación y justifica el resultado con la consulta.',
    en: 'Query sales data with SQL. Calculate revenue by region and month using filters, grouping, and joins; identify the top region and support your finding with the query.',
    fr: 'Interrogez des ventes en SQL. Calculez le chiffre d’affaires par région et par mois avec filtres, regroupements et jointures, puis justifiez la région dominante.',
    pt: 'Consulte dados de vendas com SQL. Calcule a receita por região e mês usando filtros, agrupamentos e junções; identifique a região líder e justifique pela consulta.'
  },
  'Carga un CSV en Pandas, revisa tipos de datos y valores faltantes, elimina duplicados y normaliza fechas y categorías. Entrega un resumen de los cambios y exporta el conjunto limpio.': {
    es: 'Carga un CSV en Pandas, revisa tipos de datos y valores faltantes, elimina duplicados y normaliza fechas y categorías. Entrega un resumen de los cambios y exporta el conjunto limpio.',
    en: 'Load a CSV in Pandas, inspect data types and missing values, remove duplicates, and normalize dates and categories. Summarize the changes and export the cleaned data.',
    fr: 'Chargez un CSV avec Pandas, vérifiez les types et valeurs manquantes, supprimez les doublons et normalisez dates et catégories. Résumez les changements et exportez les données nettoyées.',
    pt: 'Carregue um CSV no Pandas, verifique tipos e valores ausentes, remova duplicatas e normalize datas e categorias. Resuma as alterações e exporte os dados limpos.'
  },
  'Realiza un análisis exploratorio: describe la distribución de las variables principales, localiza valores atípicos y calcula correlaciones. Incluye tres visualizaciones y una conclusión respaldada por los datos.': {
    es: 'Realiza un análisis exploratorio: describe la distribución de las variables principales, localiza valores atípicos y calcula correlaciones. Incluye tres visualizaciones y una conclusión respaldada por los datos.',
    en: 'Perform exploratory analysis: describe key variable distributions, find outliers, and calculate correlations. Include three visualizations and a data-backed conclusion.',
    fr: 'Réalisez une analyse exploratoire : décrivez les distributions, repérez les valeurs aberrantes et calculez les corrélations. Ajoutez trois graphiques et une conclusion étayée.',
    pt: 'Faça uma análise exploratória: descreva distribuições, encontre valores atípicos e calcule correlações. Inclua três visualizações e uma conclusão baseada nos dados.'
  },
  'Prepara un tablero para responsables de negocio con tres KPI, una comparación temporal y un desglose por categoría. Justifica el tipo de gráfico de cada indicador y redacta dos recomendaciones basadas en los resultados.': {
    es: 'Prepara un tablero para responsables de negocio con tres KPI, una comparación temporal y un desglose por categoría. Justifica el tipo de gráfico de cada indicador y redacta dos recomendaciones basadas en los resultados.',
    en: 'Build a business dashboard with three KPIs, a time comparison, and a category breakdown. Justify each chart choice and write two recommendations based on the results.',
    fr: 'Créez un tableau de bord avec trois KPI, une comparaison temporelle et une ventilation par catégorie. Justifiez les graphiques et formulez deux recommandations fondées sur les résultats.',
    pt: 'Crie um painel com três KPIs, comparação temporal e divisão por categoria. Justifique cada gráfico e escreva duas recomendações com base nos resultados.'
  },
  'Elabora un modelo de amenazas para una aplicación en la nube: enumera activos, actores y límites de confianza, identifica tres amenazas y propone un control preventivo o de detección para cada una.': {
    es: 'Elabora un modelo de amenazas para una aplicación en la nube: enumera activos, actores y límites de confianza, identifica tres amenazas y propone un control preventivo o de detección para cada una.',
    en: 'Create a threat model for a cloud application: list assets, actors, and trust boundaries; identify three threats and propose a preventive or detective control for each.',
    fr: 'Élaborez un modèle de menaces cloud : listez actifs, acteurs et frontières de confiance, identifiez trois menaces et proposez un contrôle préventif ou détectif pour chacune.',
    pt: 'Elabore um modelo de ameaças para uma aplicação em nuvem: liste ativos, agentes e limites de confiança, identifique três ameaças e proponha um controle para cada uma.'
  },
  'Diseña una VPC con subredes públicas y privadas para una aplicación web. Define rutas y reglas de grupos de seguridad que permitan solo el tráfico necesario y explica cómo comprobarías que la base de datos no es pública.': {
    es: 'Diseña una VPC con subredes públicas y privadas para una aplicación web. Define rutas y reglas de grupos de seguridad que permitan solo el tráfico necesario y explica cómo comprobarías que la base de datos no es pública.',
    en: 'Design a VPC with public and private subnets for a web app. Define routes and security-group rules for required traffic only, then explain how to verify the database is private.',
    fr: 'Concevez un VPC avec sous-réseaux publics et privés. Définissez routes et règles de sécurité pour le trafic nécessaire et vérifiez que la base de données reste privée.',
    pt: 'Projete uma VPC com sub-redes públicas e privadas. Defina rotas e regras para permitir apenas o tráfego necessário e explique como confirmar que o banco não é público.'
  },
  'Configura una estrategia de auditoría con CloudTrail: indica qué eventos registrar, dónde conservar los logs y cómo detectar una modificación inesperada de permisos. Describe los primeros pasos de respuesta al incidente.': {
    es: 'Configura una estrategia de auditoría con CloudTrail: indica qué eventos registrar, dónde conservar los logs y cómo detectar una modificación inesperada de permisos. Describe los primeros pasos de respuesta al incidente.',
    en: 'Plan CloudTrail auditing: specify events to record, log storage, and how to detect unexpected permission changes. Describe the first steps in incident response.',
    fr: 'Planifiez l’audit CloudTrail : précisez les événements, le stockage des journaux et la détection des changements de droits inattendus. Décrivez les premières réponses à incident.',
    pt: 'Planeje a auditoria com CloudTrail: indique eventos, armazenamento dos logs e como detectar mudanças inesperadas de permissões. Descreva os primeiros passos da resposta a incidentes.'
  },
  'Propón un esquema de cifrado para datos almacenados en la nube. Explica el uso de claves KMS, quién puede utilizarlas, cómo rotarlas y qué registros revisar para detectar un uso no autorizado.': {
    es: 'Propón un esquema de cifrado para datos almacenados en la nube. Explica el uso de claves KMS, quién puede utilizarlas, cómo rotarlas y qué registros revisar para detectar un uso no autorizado.',
    en: 'Propose an encryption plan for cloud data. Explain KMS key usage, authorized users, rotation, and which logs reveal unauthorized access.',
    fr: 'Proposez un chiffrement des données cloud : expliquez les clés KMS, leurs utilisateurs autorisés, leur rotation et les journaux révélant un accès illicite.',
    pt: 'Proponha um plano de criptografia para dados na nuvem. Explique chaves KMS, usuários autorizados, rotação e logs que ajudam a detectar uso indevido.'
  },
  'HTML y CSS: construye una página adaptable': {
    es: 'HTML y CSS: construye una página adaptable',
    en: 'HTML and CSS: build a responsive page',
    fr: 'HTML et CSS : créer une page adaptative',
    pt: 'HTML e CSS: crie uma página responsiva'
  },
  'Tutorial práctico para estructurar una página con HTML y aplicar estilos CSS a sus componentes.': {
    es: 'Tutorial práctico para estructurar una página con HTML y aplicar estilos CSS a sus componentes.',
    en: 'Hands-on tutorial on structuring a page with HTML and styling its components with CSS.',
    fr: 'Tutoriel pratique pour structurer une page HTML et styliser ses composants avec CSS.',
    pt: 'Tutorial prático para estruturar uma página HTML e estilizar seus componentes com CSS.'
  },
  'JavaScript: manipulación del DOM': {
    es: 'JavaScript: manipulación del DOM',
    en: 'JavaScript: DOM manipulation',
    fr: 'JavaScript : manipulation du DOM',
    pt: 'JavaScript: manipulação do DOM'
  },
  'Explica cómo seleccionar, crear y actualizar elementos HTML con JavaScript.': {
    es: 'Explica cómo seleccionar, crear y actualizar elementos HTML con JavaScript.',
    en: 'Learn to select, create, and update HTML elements with JavaScript.',
    fr: 'Apprenez à sélectionner, créer et modifier des éléments HTML avec JavaScript.',
    pt: 'Aprenda a selecionar, criar e atualizar elementos HTML com JavaScript.'
  },
  'Node.js y Express: aplicación web con PostgreSQL': {
    es: 'Node.js y Express: aplicación web con PostgreSQL',
    en: 'Node.js and Express: a web app with PostgreSQL',
    fr: 'Node.js et Express : application web avec PostgreSQL',
    pt: 'Node.js e Express: aplicação web com PostgreSQL'
  },
  'Recorrido por la creación de una aplicación web con Node.js, Express y PostgreSQL.': {
    es: 'Recorrido por la creación de una aplicación web con Node.js, Express y PostgreSQL.',
    en: 'A walkthrough of building a web application with Node.js, Express, and PostgreSQL.',
    fr: 'Parcours de création d’une application web avec Node.js, Express et PostgreSQL.',
    pt: 'Passo a passo para criar uma aplicação web com Node.js, Express e PostgreSQL.'
  },
  'API REST con Express y PostgreSQL': {
    es: 'API REST con Express y PostgreSQL',
    en: 'REST API with Express and PostgreSQL',
    fr: 'API REST avec Express et PostgreSQL',
    pt: 'API REST com Express e PostgreSQL'
  },
  'Tutorial paso a paso para conectar Express con PostgreSQL y exponer operaciones REST.': {
    es: 'Tutorial paso a paso para conectar Express con PostgreSQL y exponer operaciones REST.',
    en: 'Step-by-step tutorial for connecting Express to PostgreSQL and exposing REST operations.',
    fr: 'Tutoriel étape par étape pour connecter Express à PostgreSQL et exposer des opérations REST.',
    pt: 'Tutorial passo a passo para conectar o Express ao PostgreSQL e disponibilizar operações REST.'
  },
  'SQL: filtros, agrupaciones y uniones': {
    es: 'SQL: filtros, agrupaciones y uniones',
    en: 'SQL: filters, grouping, and joins',
    fr: 'SQL : filtres, regroupements et jointures',
    pt: 'SQL: filtros, agrupamentos e junções'
  },
  'Curso de SQL que recorre consultas, agregaciones, subconsultas y joins.': {
    es: 'Curso de SQL que recorre consultas, agregaciones, subconsultas y joins.',
    en: 'SQL lessons covering queries, aggregations, subqueries, and joins.',
    fr: 'Cours SQL sur les requêtes, agrégations, sous-requêtes et jointures.',
    pt: 'Curso de SQL sobre consultas, agregações, subconsultas e junções.'
  },
  'Limpieza y transformación de datos con Pandas': {
    es: 'Limpieza y transformación de datos con Pandas',
    en: 'Data cleaning and transformation with Pandas',
    fr: 'Nettoyage et transformation de données avec Pandas',
    pt: 'Limpeza e transformação de dados com Pandas'
  },
  'Ejercicios prácticos de análisis y limpieza de datos usando Python y Pandas.': {
    es: 'Ejercicios prácticos de análisis y limpieza de datos usando Python y Pandas.',
    en: 'Hands-on data analysis and cleaning exercises with Python and Pandas.',
    fr: 'Exercices pratiques d’analyse et de nettoyage de données avec Python et Pandas.',
    pt: 'Exercícios práticos de análise e limpeza de dados com Python e Pandas.'
  },
  'Análisis exploratorio con Python y visualización': {
    es: 'Análisis exploratorio con Python y visualización',
    en: 'Exploratory analysis and visualization with Python',
    fr: 'Analyse exploratoire et visualisation avec Python',
    pt: 'Análise exploratória e visualização com Python'
  },
  'Proceso de análisis de datos con Pandas, Matplotlib y Seaborn, desde la limpieza hasta los gráficos.': {
    es: 'Proceso de análisis de datos con Pandas, Matplotlib y Seaborn, desde la limpieza hasta los gráficos.',
    en: 'A data analysis workflow with Pandas, Matplotlib, and Seaborn, from cleaning to charts.',
    fr: 'Analyse de données avec Pandas, Matplotlib et Seaborn, du nettoyage aux graphiques.',
    pt: 'Fluxo de análise de dados com Pandas, Matplotlib e Seaborn, da limpeza aos gráficos.'
  },
  'De datos sin procesar a un dashboard de KPI': {
    es: 'De datos sin procesar a un dashboard de KPI',
    en: 'From raw data to a KPI dashboard',
    fr: 'Des données brutes à un tableau de bord KPI',
    pt: 'De dados brutos a um painel de KPIs'
  },
  'Demostración de cómo preparar datos, elegir indicadores y organizarlos en un tablero claro.': {
    es: 'Demostración de cómo preparar datos, elegir indicadores y organizarlos en un tablero claro.',
    en: 'A demonstration of preparing data, choosing metrics, and organizing a clear dashboard.',
    fr: 'Démonstration de préparation des données, de choix des indicateurs et de création d’un tableau clair.',
    pt: 'Demonstração de preparação de dados, escolha de indicadores e organização de um painel claro.'
  },
  'AWS IAM: políticas y principio de mínimo privilegio': {
    es: 'AWS IAM: políticas y principio de mínimo privilegio',
    en: 'AWS IAM: policies and least privilege',
    fr: 'AWS IAM : politiques et moindre privilège',
    pt: 'AWS IAM: políticas e privilégio mínimo'
  },
  'Sesión técnica sobre políticas IAM, permisos mínimos y análisis de acceso en AWS.': {
    es: 'Sesión técnica sobre políticas IAM, permisos mínimos y análisis de acceso en AWS.',
    en: 'Technical session on IAM policies, least-privilege permissions, and AWS access analysis.',
    fr: 'Session technique sur les politiques IAM, le moindre privilège et l’analyse des accès AWS.',
    pt: 'Sessão técnica sobre políticas IAM, permissões mínimas e análise de acesso na AWS.'
  },
  'Seguridad de red en AWS VPC': {
    es: 'Seguridad de red en AWS VPC',
    en: 'AWS VPC network security',
    fr: 'Sécurité réseau dans AWS VPC',
    pt: 'Segurança de rede em AWS VPC'
  },
  'Explicación visual de subredes, tablas de rutas, NAT y grupos de seguridad de una VPC.': {
    es: 'Explicación visual de subredes, tablas de rutas, NAT y grupos de seguridad de una VPC.',
    en: 'Visual guide to VPC subnets, route tables, NAT, and security groups.',
    fr: 'Guide visuel des sous-réseaux VPC, tables de routage, NAT et groupes de sécurité.',
    pt: 'Guia visual de sub-redes VPC, tabelas de rotas, NAT e grupos de segurança.'
  },
  'Auditoría y registros de acceso con AWS CloudTrail': {
    es: 'Auditoría y registros de acceso con AWS CloudTrail',
    en: 'Auditing and access logs with AWS CloudTrail',
    fr: 'Audit et journaux d’accès avec AWS CloudTrail',
    pt: 'Auditoria e logs de acesso com AWS CloudTrail'
  },
  'Demostración de CloudTrail, registros de acceso y VPC Flow Logs para auditar actividad.': {
    es: 'Demostración de CloudTrail, registros de acceso y VPC Flow Logs para auditar actividad.',
    en: 'Demonstration of CloudTrail, access logs, and VPC Flow Logs for activity auditing.',
    fr: 'Démonstration de CloudTrail, des journaux d’accès et de VPC Flow Logs pour auditer l’activité.',
    pt: 'Demonstração do CloudTrail, logs de acesso e VPC Flow Logs para auditoria de atividades.'
  },
  'AWS KMS: claves y cifrado de datos': {
    es: 'AWS KMS: claves y cifrado de datos',
    en: 'AWS KMS: keys and data encryption',
    fr: 'AWS KMS : clés et chiffrement des données',
    pt: 'AWS KMS: chaves e criptografia de dados'
  },
  'Introducción a AWS Key Management Service y al uso de claves para proteger datos.': {
    es: 'Introducción a AWS Key Management Service y al uso de claves para proteger datos.',
    en: 'Introduction to AWS Key Management Service and using keys to protect data.',
    fr: 'Introduction à AWS Key Management Service et à l’utilisation de clés pour protéger les données.',
    pt: 'Introdução ao AWS Key Management Service e ao uso de chaves para proteger dados.'
  },
  'Evaluación integradora de conocimientos y aplicación.': {
    es: 'Evaluación integradora de conocimientos y aplicación.',
    en: 'Comprehensive assessment of knowledge and practical application.',
    fr: 'Évaluation complète des connaissances et de leur mise en pratique.',
    pt: 'Avaliação integradora de conhecimentos e aplicação prática.'
  },
  'Evaluación final: Fundamentos de Desarrollo Web Full-Stack': {
    es: 'Evaluación final: Fundamentos de Desarrollo Web Full-Stack',
    en: 'Final assessment: Full-Stack Web Development Fundamentals',
    fr: 'Évaluation finale : Fondamentaux du développement web full-stack',
    pt: 'Avaliação final: Fundamentos de desenvolvimento web full-stack'
  },
  'Evaluación final: Analítica de Datos Aplicada': {
    es: 'Evaluación final: Analítica de Datos Aplicada',
    en: 'Final assessment: Applied Data Analytics',
    fr: 'Évaluation finale : Analyse de données appliquée',
    pt: 'Avaliação final: Análise de dados aplicada'
  },
  'Evaluación final: Arquitectura Segura en la Nube': {
    es: 'Evaluación final: Arquitectura Segura en la Nube',
    en: 'Final assessment: Secure Cloud Architecture',
    fr: 'Évaluation finale : Architecture cloud sécurisée',
    pt: 'Avaliação final: Arquitetura segura na nuvem'
  }
};

const translationCache = new Map();
const languageCache = new Map();
const waitingTranslations = [];
let activeTranslations = 0;
const MAX_ACTIVE_TRANSLATIONS = 4;

function toPlainObject(value) {
  const plain = value && typeof value.toJSON === 'function' ? value.toJSON() : value;
  return JSON.parse(JSON.stringify(plain));
}

function supportedLanguage(value) {
  const code = String(value || '').trim().toLowerCase().split(/[-_,;]/)[0];
  return supportedLanguages.has(code) ? code : null;
}

function requestedLanguage(req) {
  const queryLanguage = supportedLanguage(req.query && req.query.lang);
  if (queryLanguage) return queryLanguage;

  const accepted = String(req.get('Accept-Language') || '')
    .split(',')
    .map((item, index) => {
      const [tag, quality] = item.trim().split(';q=');
      return {
        language: supportedLanguage(tag),
        quality: quality === undefined ? 1 : Number(quality),
        index
      };
    })
    .filter((item) => item.language && item.quality > 0)
    .sort((left, right) => right.quality - left.quality || left.index - right.index);
  return accepted[0]?.language || 'es';
}

async function sourceLanguage(course) {
  const association = course.idiomaImparticion || course.idioma_imparticion;
  const associatedCode = association && (association.codigo_iso || association.code);
  const knownCode = supportedLanguage(associatedCode);
  if (knownCode) return knownCode;

  const languageId = course.idioma_imparticion_id;
  if (!languageId) return 'es';
  const id = Number(languageId);
  if (!Number.isInteger(id) || id < 1) return 'es';
  if (!languageCache.has(id)) {
    languageCache.set(
      id,
      Idioma.findByPk(id)
        .then((language) => supportedLanguage(language && language.codigo_iso) || 'es')
        .catch(() => 'es')
    );
  }
  return languageCache.get(id);
}

async function withTranslationSlot(work) {
  if (activeTranslations >= MAX_ACTIVE_TRANSLATIONS) {
    await new Promise((resolve) => waitingTranslations.push(resolve));
  }
  activeTranslations += 1;
  try {
    return await work();
  } finally {
    activeTranslations -= 1;
    waitingTranslations.shift()?.();
  }
}

function decodeEntities(value) {
  return value
    .replace(/&amp;/g, '&')
    .replace(/&quot;/g, '"')
    .replace(/&#39;|&apos;/g, "'")
    .replace(/&lt;/g, '<')
    .replace(/&gt;/g, '>');
}

async function translateOnlineChunk(text, source, target) {
  return withTranslationSlot(async () => {
    const controller = new AbortController();
    const timeout = setTimeout(() => controller.abort(), 2500);
    try {
      const query = new URLSearchParams({
        q: text,
        langpair: `${source}|${target}`
      });
      const response = await fetch(
        `https://api.mymemory.translated.net/get?${query.toString()}`,
        { signal: controller.signal, headers: { Accept: 'application/json' } }
      );
      if (!response.ok) return text;
      const body = await response.json();
      if (body.responseStatus && Number(body.responseStatus) !== 200) return text;
      const translated = body.responseData && body.responseData.translatedText;
      if (typeof translated !== 'string' || !translated.trim()) return text;
      return decodeEntities(translated.trim());
    } catch {
      return text;
    } finally {
      clearTimeout(timeout);
    }
  });
}

function splitForTranslation(text, maximumLength = 450) {
  const chunks = [];
  let start = 0;
  while (start < text.length) {
    let end = Math.min(start + maximumLength, text.length);
    if (end < text.length) {
      const boundary = text.lastIndexOf(' ', end);
      if (boundary > start + 100) end = boundary;
    }
    chunks.push(text.slice(start, end));
    start = end;
  }
  return chunks;
}

async function translateOnline(text, source, target) {
  const chunks = splitForTranslation(text);
  if (chunks.length === 1) return translateOnlineChunk(text, source, target);
  const translatedChunks = await Promise.all(
    chunks.map((chunk) => translateOnlineChunk(chunk, source, target))
  );
  return translatedChunks.join('');
}

function translateText(text, source, target) {
  if (typeof text !== 'string' || !text.trim()) return Promise.resolve(text);
  const local = localTranslations[text];
  if (local) return Promise.resolve(local[target] || text);
  if (source === target) return Promise.resolve(text);

  const key = `${source}|${target}|${text}`;
  if (!translationCache.has(key)) {
    const translation = translateOnline(text, source, target).then((value) => {
      if (value === text) translationCache.delete(key);
      return value;
    });
    translationCache.set(key, translation);
  }
  return translationCache.get(key);
}

function addTextFields(object, fields, targets) {
  if (!object || typeof object !== 'object') return;
  for (const field of fields) {
    if (typeof object[field] === 'string') targets.push({ object, field });
  }
}

function courseTextFields(course) {
  const targets = [];
  addTextFields(course, ['titulo', 'descripcion_general', 'objetivos', 'nivel'], targets);
  for (const module of course.modulos || []) {
    addTextFields(module, ['titulo', 'descripcion'], targets);
    for (const activity of module.actividades || []) {
      addTextFields(activity, ['titulo', 'descripcion'], targets);
      for (const resource of activity.recursos || []) {
        addTextFields(resource, ['titulo', 'descripcion'], targets);
      }
    }
  }
  for (const evaluation of course.evaluacionesFinales || []) {
    addTextFields(evaluation, ['titulo', 'descripcion'], targets);
  }
  return targets;
}

function courseTextFingerprint(courseValue) {
  const course = toPlainObject(courseValue);
  return JSON.stringify(courseTextFields(course).map(({ object, field }) => object[field]));
}

function invalidateCourseTranslations(courseValue) {
  const course = toPlainObject(courseValue);
  const texts = new Set(
    courseTextFields(course).map(({ object, field }) => object[field])
  );
  for (const key of translationCache.keys()) {
    const firstSeparator = key.indexOf('|');
    const secondSeparator = key.indexOf('|', firstSeparator + 1);
    if (texts.has(key.slice(secondSeparator + 1))) translationCache.delete(key);
  }
}

async function translateCourse(courseValue, targetLanguage) {
  const course = toPlainObject(courseValue);
  const target = supportedLanguage(targetLanguage) || 'es';
  const source = await sourceLanguage(course);
  const targets = courseTextFields(course);

  const uniqueTexts = [...new Set(targets.map(({ object, field }) => object[field]))];
  const translatedTexts = await Promise.all(
    uniqueTexts.map((text) => translateText(text, source, target))
  );
  const translations = new Map(
    uniqueTexts.map((text, index) => [text, translatedTexts[index]])
  );
  for (const { object, field } of targets) {
    object[field] = translations.get(object[field]);
  }
  return course;
}

async function translateCourses(courses, targetLanguage) {
  return Promise.all(courses.map((course) => translateCourse(course, targetLanguage)));
}

module.exports = {
  requestedLanguage,
  translateCourse,
  translateCourses,
  courseTextFingerprint,
  invalidateCourseTranslations
};
