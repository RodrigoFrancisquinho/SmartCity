create database SmartLifeCity_BD;
use SmartLifeCity_BD;

-- CHECK analisa a entrada
-- regerx e um padrao de texto que define a extrutura válida do texto que entra na bd
-- so usei o delimiter para que a bd fosse criada toda de uma vez
-- index servem para otimizar a pesquisa daquelas variaveis bastante requisitadas em analise de dados (ex: email)

-- Mysql tu dizes que algo acabou com ';', o delimiter muda essa variavel e o codigo roda tudo ate 
-- encontrar o simbolo que tu puseste

delimiter $$
create table Pais (
    ID_Pais smallint primary key auto_increment,
    Nome varchar(50) not null unique
        check (Nome regexp '^[A-Z][a-zA-ZÀ-ÿ ]+$')
);

create table Distrito (
    ID_Distrito mediumint primary key auto_increment,
    Nome varchar(50) not null unique
		check (Nome regexp '^[A-Z][a-zA-ZÀ-ÿ ]+$'),
    ID_Pais smallint not null,
    foreign key (ID_Pais) references Pais(ID_Pais) 
		on delete restrict 
		on update cascade 
);

create table CidadeConcelho (
    ID_CidadeConcelho mediumint primary key auto_increment,
    Nome varchar(50) not null 
		check (Nome regexp '^[A-Z][a-zA-ZÀ-ÿ ]+$'),
    ID_Distrito mediumint not null,
    foreign key (ID_Distrito) references Distrito(ID_Distrito) 
		on delete restrict 
		on update cascade 
);

create table Localidade (
    ID_Localidade mediumint primary key auto_increment,
    Nome varchar(50) not null
		check (Nome regexp '^[A-Z][a-zA-ZÀ-ÿ1-9 ]+$'),
    ID_CidadeConcelho mediumint not null,
    unique (Nome, ID_CidadeConcelho),
    foreign key (ID_CidadeConcelho) references CidadeConcelho(ID_CidadeConcelho) 
		on delete restrict 
		on update cascade 
);

create table ZonaAmbiental(
    ID_Zona mediumint not null primary key auto_increment,
    NomeZona varchar(70) not null unique,
    TipoZona enum('industrial','mista','residencial','verde'),
    PopulacaoEstimada int default 0
);

create table CodigoPostal (
    ID_CodigoPostal int primary key auto_increment,
    CodigoPostal char(8) not null
		check (CodigoPostal REGEXP '^[0-9]{4}-[0-9]{3}$'),
    ID_Localidade mediumint not null,
    ID_Zona mediumint,
    foreign key (ID_Localidade) references Localidade(ID_Localidade) 
		on delete restrict 
		on update cascade,
    foreign key (ID_Zona) references ZonaAmbiental(ID_Zona) 
		on delete restrict 
		on update cascade 
);

create table Familia(
    ID_familia bigint not null primary key auto_increment,
    Designacao varchar(50) not null unique,
    ID_CodigoPostal int not null,
    EnderecoResidencial varchar(50),
    TipoHabitacao enum('apartamento','condominio','moradia'),
    foreign key (ID_CodigoPostal) references CodigoPostal(ID_CodigoPostal) 
		on delete restrict 
		on update cascade 
);

create table Cidadao (
    ID_Cidadao bigint primary key auto_increment,
    Nome_Completo varchar(100) not null
		check (Nome_Completo REGEXP '^[A-Z]{1}[a-zA-ZÀ-ÿ ]+$'),
    Data_Nascimento DATE,
    Genero enum('Masculino','Feminino'),
    Email varchar(100) not null unique
		check (Email regexp '^[a-zA-Z0-9.]+@[a-zA-Z0-9.]+\\.[a-zA-Z]{2,}$'),
    Telefone char(9) not null unique
		check (Telefone regexp '^[0-9]{9}$'),
    Rua_Avenida_TipoVia varchar(100),
    NumeroPorta smallint,
    Andar tinyint,
    LadoDirecao enum('Esquerdo','Direito'),
    Profissao varchar(50),
    DataRegistro date,
    ID_CodigoPostal int not null,
    ID_familia bigint not null,
    foreign key (ID_CodigoPostal) references CodigoPostal(ID_CodigoPostal) 
		on delete restrict 
		on update cascade,
    foreign key (ID_familia) references Familia(ID_familia) 
		on delete restrict 
		on update cascade 
);

create table Consentimento(
    ID_Consentimento int not null primary key auto_increment,
    TipoEntidade enum('publica','privada','ONG'),
    DataAutorizacao date,
    DataRevogacao date,
    Status enum('ativo','revogado'),
    ID_Cidadao bigint,
    foreign key(ID_Cidadao) references Cidadao(ID_Cidadao) 
		on delete cascade 
		on update cascade
);

create table HabitoSustentavel(
    ID_Habito int not null primary key auto_increment,
    TipoHabito enum('reciclagem','transporte partilhado','atividade fisica','poupanca energetica'),
    Frequencia enum('diaria','semanal','ocasional'),
    NivelEngajamento tinyint 
		check (NivelEngajamento between 0 and 5),
    DataInicio date,
    DataFim date,
    ID_Cidadao bigint,
    foreign key(ID_Cidadao) references Cidadao(ID_Cidadao) 
		on delete cascade 
		on update cascade
);

-- SENSORES
create table Sensor(
    ID_Sensor int not null primary key auto_increment,
    TipoSensor enum('temperatura','humidade','qualidade do ar','ruido','energia','agua'),
    Fabricante varchar(50),
    DataInstalacao date,
    LatitudeAtual decimal(9,6),
    LongitudeAtual decimal(9,6),
    Estado enum('ativo','desativado','em manutencao'),
    ID_Zona mediumint not null,
    foreign key(ID_Zona) references ZonaAmbiental(ID_Zona) 
		on update restrict 
		on delete restrict
);

create table LeituraSensor(
    ID_Leitura bigint not null auto_increment,
    DataHora datetime,
    ValorMedido decimal(6,2),
    UnidadeMedida varchar(15),
    EstadoMedicao enum('valido','anomalo','ausente'),
    ID_Sensor int,
    primary key (ID_Leitura, ID_Sensor),
    foreign key(ID_Sensor) references Sensor(ID_Sensor) 
		on delete restrict 
		on update cascade
);

create table RelatorioAnalitico(
    ID_Relatorio int not null primary key auto_increment,
    TipoRelatorio enum('Cidadania','Energia','Mobilidade','Ambiental'),
    PeriodoAnalise date,
    DataGeracao date,
    ResponsavelGeracao Varchar(70),
    ID_Zona mediumint not null,
    foreign key(ID_Zona) references ZonaAmbiental(ID_Zona) 
		on update cascade 
		on delete cascade
);

-- Veiculo
create table Marca(
    ID_Marca tinyint not null auto_increment primary key,
    NomeMarca varchar(20) not null unique 
		check (NomeMarca regexp '^[A-Z]{1}[a-zA-Z ]+$')
);

create table TipoVeiculo(
    ID_TipoVeiculo tinyint not null auto_increment primary key,
    TipoVeiculo enum('Carro eletrico','Trotinete','Bicicleta') not null
);

create table Modelo(
    ID_Modelo smallint not null auto_increment primary key,
    NomeModelo varchar(40) not null unique
		check (NomeModelo regexp '^[A-Z]{1}[a-zÀ-ÿ ]+$'),
    AutonomiaKm int,
    ID_Marca tinyint not null,
    ID_TipoVeiculo tinyint not null,
    foreign key (ID_Marca) references Marca(ID_Marca) 
		on delete restrict 
		on update cascade,
    foreign key (ID_TipoVeiculo) references TipoVeiculo(ID_TipoVeiculo) 
		on delete restrict 
		on update cascade 
);

create table EstacaoMobilidade(
    ID_Estacao smallint not null primary key auto_increment,
    NomeEstacao varchar(50) not null unique 
		check (NomeEstacao regexp '^[A-Z]{1}[a-z ]+$'),
    Endereco varchar(50),
    Capacidade tinyint,
    Latitude decimal(9,6),
    Longitude decimal(9,6)
);

create table Veiculo(
    ID_Veiculo int not null primary key auto_increment,
    ID_Modelo smallint not null,
    ID_Estacao smallint not null,
    NivelBateria tinyint 
		check(NivelBateria between 0 and 100),
	Matricula varchar(15) not null unique
		check (Matricula regexp '^[A-Z0-9]{2}-[A-Z0-9]{2}-[A-Z0-9]{2}$'),
    Estado enum('em uso','manutencao','disponivel'),
    LatitudeAtual decimal(9,6),
    LongitudeAtual decimal(9,6),
    foreign key(ID_Modelo) references Modelo(ID_Modelo) 
		on delete restrict 
		on update cascade,
    foreign key(ID_Estacao) references EstacaoMobilidade(ID_Estacao) 
		on delete restrict 
		on update restrict
);

create table Reserva(
    ID_Reserva int not null auto_increment,
    DataHoraInicio datetime,
    DataHoraFimPrevisto datetime,
    EstadoReserva enum('Cancelada','Concluida','Ativa'),
    ID_Veiculo int not null,
    ID_Cidadao bigint,
    primary key(ID_Reserva),
    foreign key(ID_Veiculo) references Veiculo(ID_Veiculo) 
		on delete cascade 
		on update cascade,
    foreign key(ID_Cidadao) references Cidadao(ID_Cidadao) 
		on update restrict 
		on delete restrict
);

create table Viagem(
    ID_Viagem int primary key auto_increment,
    DistanciaPercorrida double,
    Duracao time,
    CustoFinal decimal(7,2),
    CO2Evitado decimal(6,3),
    DataHoraInicioEfetiva datetime not null,
    DataHoraFimEfetiva datetime not null,
    ID_Reserva int not null,
    foreign key(ID_Reserva) references Reserva(ID_Reserva) 
		on delete cascade 
		on update cascade
);

-- 5. programa sustentavel
create table ProgramaSustentavel(
    ID_Programa smallint auto_increment primary key,
    NomePrograma varchar(70) not null unique
		check (NomePrograma regexp '^[A-Z][a-zA-Z ]+$'),
    Descricao text,
    DataInicio date,
    DataFim date,
    PontuacaoMaxima decimal(8,2),
    TipoPrograma enum('Reciclagem','Energia','Mobilidade','Bem-Estar')
);

create table Desafio(
    ID_desafio mediumint auto_increment,
    DescricaoDesafio text,
    CriterioAvaliacao text,
    RecompensaAssociada varchar(50),
    ID_Programa smallint not null,
    primary key (ID_desafio, ID_Programa),
    foreign key(ID_Programa)references ProgramaSustentavel(ID_Programa) 
		on delete cascade 
		on update cascade
);

create table Participacao(
    ID_Participacao int auto_increment primary key,
    DataInicio date,
    DataConclusao date,
    PontosObtidos double,
    StatusParticipacao enum('ativo','concluido','cancelado'),
    ID_Cidadao bigint,
    ID_Programa smallint not null,
    foreign key (ID_Cidadao) references Cidadao(ID_Cidadao) 
		on delete cascade 
		on update cascade,
    foreign key (ID_Programa) references ProgramaSustentavel(ID_Programa) 
		on delete cascade 
		on update cascade
);

create table Recompensa(
    ID_Recompensa int auto_increment primary key,
    TipoRecompensa enum('Voucher','Bilhete','Desconto'),
    ValorMonetario decimal(7,2),
    Parceiro varchar(50),
    DataValidade date,
    ID_Cidadao bigint,
    foreign key (ID_Cidadao) references Cidadao(ID_Cidadao) 
		on delete cascade 
		on update cascade
);

create index index_cidadao_email on Cidadao(Email);
create index index_cidadao_telefone on Cidadao(Telefone);
create index index_leituras_datahora on LeituraSensor(DataHora);
create index index_veiculo_estado on Veiculo(Estado);
$$

delimiter ;