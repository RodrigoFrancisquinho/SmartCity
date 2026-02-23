-- view 1
-- criacao de um ranking de pontuacao entre os cidadaos
create view View_RankingCidadaos as
	with Cte_AnalisePontos as(
		select participacao.ID_Cidadao, sum(Participacao.PontosObtidos) as TotalPontos
        from  participacao
        group by ID_Cidadao
    )
 
	select Cidadao.Nome_Completo, ZonaAmbiental.NomeZona, ifnull(TotalPontos,0) as TotalPontos, rank() over(order by TotalPontos desc) as Ranking
    from ZonaAmbiental
    join Codigopostal 
    on Zonaambiental.ID_Zona = CodigoPostal.ID_Zona
    join Cidadao
    on Codigopostal.ID_CodigoPostal = Cidadao.ID_CodigoPostal
    join Cte_AnalisePontos
    on Cidadao.ID_Cidadao = Cte_AnalisePontos.ID_Cidadao;
    
select * from View_RankingCidadaos;

-- view 2
-- Mostra os sensores com leituras anómalas ou que estejam fora de serviço.
create view View_SensoresAnomalos as
	select Sensor.ID_Sensor, Sensor.TipoSensor, LeituraSensor.DataHora, ZonaAmbiental.NomeZona
    from Sensor
    join leiturasensor
    on sensor.ID_Sensor = leiturasensor.ID_Sensor
    join zonaambiental
    on sensor.ID_Zona = zonaambiental.ID_Zona
    where leiturasensor.EstadoMedicao = 'anomalo' or sensor.Estado in('em manutencao','desativado');
    
select * from View_SensoresAnomalos;
    
-- view 3
-- tabela que mostra a bateria media e quantos lugares disponiveis ha em cada estacao
create view View_EstadoEstacoes as
	with Cte_estacoes as(
		select Veiculo.ID_Estacao,count(veiculo.ID_Veiculo) as NumeroVeiculos, avg(veiculo.NivelBateria) as BateriaMedia
        from Veiculo
        group by Veiculo.ID_Estacao
    )

	select estacaomobilidade.NomeEstacao, ifnull(NumeroVeiculos,0) as NumeroCarros, (EstacaoMobilidade.Capacidade - ifnull(NumeroVeiculos,0)) as LugaresLivres, ifnull(BateriaMedia,0)  as BateriaMedia
    from estacaomobilidade
    left join Cte_estacoes
    on estacaomobilidade.ID_Estacao = Cte_estacoes.ID_Estacao
    group by estacaomobilidade.NomeEstacao;
    
select * from View_EstadoEstacoes;
    
-- view 4
-- Vai mostrar os cidadaos que nao tem nenhuma reserva
create view View_CidadaosSemMobilidade as
	select Nome_Completo, Email
	from Cidadao
	where not exists (
		select cidadao.ID_Cidadao
		from Reserva 
		where Reserva.ID_Cidadao = Cidadao.ID_Cidadao
);

select * from View_CidadaosSemMobilidade;

-- view 5
-- Mostra um pequeno resumo por família: total de viagens, km percorridos, custos e CO2 poupado.
create view View_DespesasFamilia as
	with CTE_Despesas as(
		select cidadao.ID_familia, 
			Count(viagem.ID_Viagem) as total_viagens, 
			sum(viagem.DistanciaPercorrida) as Percurso_Percorrido, 
			SUM(Viagem.CustoFinal) as Total_Gasto_Euros, 
			SUM(Viagem.CO2Evitado) as CO2_Poupado_Gramas
		from cidadao
		left join Reserva
		on reserva.ID_Cidadao = cidadao.ID_Cidadao
		left join Viagem
		on viagem.ID_Reserva = reserva.ID_Reserva
        group by cidadao.ID_familia
    )

	select familia.Designacao, 
		IFNULL(total_viagens,0) as total_viagens,
		IFNULL(Percurso_Percorrido,0) as Percurso_Percorrido,
		IFNULL(Total_Gasto_Euros,0) as Total_Gasto_Euros,
		IFNULL(CO2_Poupado_Gramas,0) as CO2_Poupado_Gramas
    from familia
    left join CTE_Despesas
    on CTE_Despesas.ID_familia = familia.ID_familia;
    
select * from View_DespesasFamilia;

-- view 6
-- Vai mostrar os veiculos e os sensores em manutencao
create view Mostrar_avariados as
	select  veiculo.ID_Veiculo ,veiculo.Estado
    from Veiculo
    where Veiculo.Estado = 'manutencao'
		union
	select sensor.ID_Sensor, sensor.Estado
    from sensor
    where sensor.Estado = 'em manutencao';

select * from Mostrar_avariados;

-- view 7
-- mostra quantas viagens e quanto dinheiro cada uma ganhou, agrupado por estações
create view vw_Campanha	as
	with FaturaPorEstacao as (
    select Veiculo.ID_Estacao, 
        COUNT(Viagem.ID_Viagem) as QtdViagens,
        SUM(Viagem.CustoFinal) as TotalFaturado
    from Veiculo
    join Reserva on Veiculo.ID_Veiculo = Reserva.ID_Veiculo
    join Viagem on Reserva.ID_Reserva = Viagem.ID_Reserva
    group by Veiculo.ID_Estacao
)
	select 
		EstacaoMobilidade.NomeEstacao,
		IFNULL(FaturaPorEstacao.QtdViagens, 0) as Numero_Viagens_Realizadas,
		IFNULL(FaturaPorEstacao.TotalFaturado, 0) as Dinheiro
	from EstacaoMobilidade
	left join FaturaPorEstacao on EstacaoMobilidade.ID_Estacao = FaturaPorEstacao.ID_Estacao
	order by Dinheiro desc;
    
select * from vw_Campanha;
    

-- view 8
-- Mostra carros elétricos com autonomia superior ás trotinetes
create view vw_CompararCarros as
with Autonomia_CTE as(
	select Max(AutonomiaKm) 
	from modelo 
	join tipoveiculo 
	on modelo.ID_TipoVeiculo = TipoVeiculo.ID_TipoVeiculo 
	where TipoVeiculo = 'Trotinete'
    )

	select veiculo.ID_Veiculo, modelo.NomeModelo,cidadao.Nome_Completo
    from modelo
    join tipoveiculo
    on  modelo.ID_TipoVeiculo = TipoVeiculo.ID_TipoVeiculo
    join veiculo
    on veiculo.ID_Modelo = modelo.ID_Modelo
    join Reserva
    on veiculo.ID_Veiculo = reserva.ID_Veiculo
    join cidadao
    on cidadao.ID_Cidadao = reserva.ID_Cidadao
    where TipoVeiculo = 'Carro eletrico' and modelo.AutonomiaKm > (select * from Autonomia_CTE);
                                                                        
select * from vw_CompararCarros;
			

-- view 9
-- Mostra os veiculos disponiveis que tem menos bateria que os que estão em manutencao
create view analisebateria as
	with BateriaManutecao_Cte as(
		select NivelBateria
		from veiculo
		where estado = 'manutencao'
    )

	select veiculo.ID_Veiculo, veiculo.NivelBateria
	from veiculo
	where  Estado = 'disponivel' and NivelBateria < any(select * from BateriaManutecao_Cte);

select * from analisebateria;

-- view 10
-- fazer um ranking em cada programa sustentavel
create view RankingSustentavel as
	with AnalisePontuacao as(
		select Participacao.ID_Cidadao, sum(PontosObtidos) as PontuacaoTotal
        from Participacao
        where StatusParticipacao = 'concluido'
        group by Participacao.ID_Cidadao
        )
        
	select Cidadao.Nome_Completo, Ifnull(PontuacaoTotal,0) as Pontuacao,ZonaAmbiental.NomeZona as Zona,Dense_Rank() over(order by PontuacaoTotal desc) as Ranking
    from AnalisePontuacao
	join Cidadao
    on AnalisePontuacao.ID_Cidadao = Cidadao.ID_Cidadao
    join CodigoPostal
    on Cidadao.ID_CodigoPostal = CodigoPostal.ID_CodigoPostal
    join ZonaAmbiental
    on CodigoPostal.ID_Zona = ZonaAmbiental.ID_Zona;
    
select * from RankingSustentavel;

-- procedimento 1
-- analisa o total de pontos de cada cidadao e se algum tiver mais que 500 emite um voucher para ele
delimiter $$
create procedure sp_EmitirVoucher (in CidadaoID int, in Valor decimal(7,2))
begin
	declare v_TotalPontos double;
    
    select IFNULL(SUM(PontosObtidos),0) INTO v_TotalPontos
    from Participacao
    where ID_Cidadao = CidadaoID;

	if v_TotalPontos >= 500 then
		insert into Recompensa (TipoRecompensa, ValorMonetario, Parceiro, DataValidade, ID_Cidadao)
        values('Voucher', Valor, 'SmartCity Rewards',DATE_ADD(CURDATE(), INTERVAL 1 YEAR),CidadaoID);
	end if;
end $$
delimiter ;


-- procedimento 2
-- Insere os dados finais de uma viagem
delimiter $$
create procedure sp_RegistarViagemCompleta (in ReservaID int, in Distancia double, InicioHora datetime, FimHora datetime)
begin
	insert into Viagem(DistanciaPercorrida, DataHoraInicioEfetiva, DataHoraFimEfetiva, ID_Reserva)
    values(Distancia,InicioHora,FimHora,ReservaID);
end $$
delimiter ;


-- function 1
-- Recebe o ID de um cidadão e classifica-o com base no total de CO2 poupado.
delimiter $$
create function fn_NivelEcologico(p_IDCidadao int) 
returns varchar(100)
deterministic
reads sql data
begin
    declare v_TotalCO2 decimal(10,3);
    declare v_Classificacao varchar(100);

    select IFNULL(SUM(Viagem.CO2Evitado), 0) INTO v_TotalCO2
    from Viagem
    join Reserva 
    on Viagem.ID_Reserva = Reserva.ID_Reserva
    where Reserva.ID_Cidadao = p_IDCidadao;

    if v_TotalCO2 <= 0 then
        set v_Classificacao = 'Sem Dados / Inativo';
    elseif v_TotalCO2 < 5 then
        set v_Classificacao = 'Iniciante Ecológico';
    elseif v_TotalCO2 >= 5 and v_TotalCO2 < 20 then
        set v_Classificacao = 'Eco-Friendly';
    else
        set v_Classificacao = 'Herói Ambiental';
    end if;

    return v_Classificacao;
end $$

DELIMITER ; 