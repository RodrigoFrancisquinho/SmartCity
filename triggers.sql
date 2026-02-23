-- trigger 1 
delimiter $$
create trigger analise_dia
before insert on Viagem
for each row
begin
    if new.DataHoraFimEfetiva < new.DataHoraInicioEfetiva then
        signal sqlstate '45000'
            set message_text = 'ERRO: Data de fim não pode ser anterior à data de início.';    
    end if;
end$$
delimiter ;

-- trigger 2
delimiter $$
create trigger trg_ValidarReservaVeiculo
before insert on Reserva
for each row
begin
    declare v_estado varchar(20);
    declare v_bateria TINYINT;

    select Estado, NivelBateria into v_estado, v_bateria 
    from Veiculo 
    where ID_Veiculo = new.ID_Veiculo;

    if v_estado != 'disponivel' then
        signal sqlstate '45000' 
        set message_text = 'Erro: O veículo selecionado não está disponível para reserva.';
    end if;
    
    if v_bateria <= 0 then
		set v_bateria = 0;
        
	end if;

    IF v_bateria < 20 THEN
        signal sqlstate '45000' 
        set message_text = 'Erro: O veículo tem menos de 20% de bateria.';
    end if;
end$$
delimiter ;

-- trigger 3 
delimiter $$
create trigger tr_gasto_energia
after insert on Viagem
for each row
begin
    declare v_id_veiculo int;
    declare v_bateria_atual decimal(6,2);
    declare v_bateria_nova decimal(6,2);

    select ID_Veiculo into v_id_veiculo
    from Reserva
    where ID_Reserva = new.ID_Reserva;

    select NivelBateria into v_bateria_atual
    from Veiculo
    where ID_Veiculo = v_id_veiculo;

    set v_bateria_nova = v_bateria_atual - (new.DistanciaPercorrida / 3);
    if v_bateria_nova < 0 then
        set v_bateria_nova = 0;
    end if;

    update Veiculo
    set 
        Estado = 'disponivel',
        NivelBateria = v_bateria_nova
    where ID_Veiculo = v_id_veiculo;

end$$
delimiter ;

-- trigger 4
delimiter $$
create trigger trg_AtualizaPopulacaoZona
after insert on cidadao
for each row
begin
	declare v_IDZona smallint;
    
    select ID_Zona into v_IDZona
    from CodigoPostal
    where ID_CodigoPostal = new.ID_CodigoPostal;
    
    if v_IDZona is not null then
		update zonaambiental
        set PopulacaoEstimada = PopulacaoEstimada +1
        where ID_Zona = v_IDZona;
        
    end if;
end$$
delimiter ;

-- trigger 5
delimiter $$
create trigger trg_DeletePopulacaoZona
after delete on cidadao
for each row
begin
	declare v_IDZona smallint;
    
    select ID_Zona into v_IDZona
    from CodigoPostal
    where ID_CodigoPostal = old.ID_CodigoPostal;
    
    if v_IDZona is not null then
		update zonaambiental
        set PopulacaoEstimada = PopulacaoEstimada -1
        where ID_Zona = v_IDZona;
        
    end if;
end$$
delimiter ;

-- trigger 6
delimiter $$
create trigger trg_AtualizaPopulacaoNovaZona
after update on cidadao
for each row
begin
	declare v_IDZona smallint;
    declare new_IDZona smallint;
    
    select ID_Zona into v_IDZona
    from CodigoPostal
    where ID_CodigoPostal = old.ID_CodigoPostal;
    
    if v_IDZona is not null then
		update zonaambiental
        set PopulacaoEstimada = PopulacaoEstimada -1
        where ID_Zona = v_IDZona;
	
    end if;
        
	select ID_Zona into new_IDZona
    from CodigoPostal
    where ID_CodigoPostal = new.ID_CodigoPostal;
    
    if new_IDZona is not null then
		update zonaambiental
        set PopulacaoEstimada = PopulacaoEstimada +1
        where ID_Zona = new_IDZona;
        
    end if;
end$$
delimiter ;


-- trigger 7
delimiter $$
create trigger trg_ValidaDatasCidadao
before insert on cidadao
for each row
begin

	if new.Data_Nascimento > current_date() then
		signal sqlstate '45000'
			set message_text = "Erro! Tu nao podes nascer no futuro.";
            
	end if;
    
	if new.DataRegistro < new.Data_Nascimento then
		signal sqlstate '45000'
			set message_text = "Erro! Nao podes te registrar antes de nascer.";
            
	end if;

end$$
delimiter ;

-- trigger 8
delimiter $$
create trigger trg_Validaresidencia
before insert on Cidadao
for each row
begin
	declare v_morada_familia varchar(50);
    declare v_codigopostal_familia smallint;
    
    select EnderecoResidencial, ID_CodigoPostal into v_morada_familia, v_codigopostal_familia
    from Familia
    where ID_familia = new.ID_familia;
    
    if new.Rua_Avenida_TipoVia is not null then
        if v_morada_familia like concat('%', NEW.Rua_Avenida_TipoVia, '%') then
			if new.ID_CodigoPostal != v_codigopostal_familia then
				SIGNAL SQLSTATE '45000'
					SET MESSAGE_TEXT = 'Inconsistência: Morada idêntica à família, mas Código Postal diferente.';
			end if;
		end if;
    end if;
end$$
delimiter ;

-- trigger 9
delimiter $$
create trigger trg_ValidaConsentimento
before insert on Consentimento
for each row
begin

	if new.DataRevogacao is not null and new.DataAutorizacao is not null then
		if new.DataRevogacao < new.DataAutorizacao then
			signal sqlstate '45000'
				set message_text = "Erro!A data de revogacao nao pode ser antes data de autorizacao.";
            
		end if;
	end if;
end$$
delimiter ;

-- trigger 10
delimiter $$
create trigger trg_ValidaDatasHabito
before insert on HabitoSustentavel
for each row
begin

	if new.DataInicio is not null and new.DataFim is not null then
		if new.DataFim < new.DataInicio then
			signal sqlstate '45000'
				set message_text = "Erro!A data de fim nao pode ser antes data de inicio.";
		end if;
	end if;
end$$
delimiter ;

-- trigger 11
delimiter $$
create trigger  trg_DetetaAnomaliaSensor
before insert on LeituraSensor
for each row
begin
	declare v_TipoSensor enum('temperatura','humidade','qualidade do ar','ruido','energia','agua');
    
    select TipoSensor into v_TipoSensor
    from Sensor
    where ID_Sensor = new.ID_Sensor;
    
    if v_TipoSensor  is not null then
		if v_TipoSensor = 'temperatura' then
			if new.ValorMedido < -20 or new.ValorMedido > 50 then
                set new.EstadoMedicao  = 'anomalo';
                
			else
				set new.EstadoMedicao  = 'valido';
                
			end if;
		end if;
	
		if v_TipoSensor = 'humidade' then
			if new.ValorMedido < 0 or new.ValorMedido > 100 then
                set new.EstadoMedicao = 'anomalo';
                
			else
				set new.EstadoMedicao = 'valido';
			end if;
		end if;
        
		if v_TipoSensor = 'qualidade do ar' then
			if new.ValorMedido < 0 then
                set new.EstadoMedicao = 'anomalo';
                
			else
				set new.EstadoMedicao = 'valido';
			end if;
		end if;
	
		if v_TipoSensor in ('ruido','agua','energia') then
			if new.ValorMedido < 0 then
                set new.EstadoMedicao = 'anomalo';
                
			else
				set new.EstadoMedicao = 'valido';
			end if;
		end if;
	end if;
end$$
delimiter ;

-- trigger 12
delimiter $$
create trigger trg_BloqueiaSensorInativo
before insert on LeituraSensor
for each row
begin
	declare v_EstadoSensor enum('ativo','desativado','em manutencao');
    
    select Estado into v_EstadoSensor
    from Sensor
    where ID_Sensor = new.ID_Sensor;
    
    if v_EstadoSensor != 'ativo' then
		Signal Sqlstate '45000'
			set Message_text = "Erro! O sensor esta desativado";
	end if;
end$$
delimiter ;

-- trigger 13
delimiter $$
create trigger trg_ValidaDatasRelatorio
before insert on RelatorioAnalitico
for each row
begin
	if	new.DataGeracao is not null and new.PeriodoAnalise is not null then
		if new.DataGeracao < new.PeriodoAnalise then
			Signal Sqlstate '45000'
				set Message_text = "Erro! O relatorio nao pode ser criado antes do periodo analise";
		end if;
    end if;
end$$
delimiter ;

-- trigger 14
delimiter $$
create trigger trg_VerificaCapacidadeEstacao
before insert on Veiculo
for each row
begin
	declare v_Capacidade tinyint;
    declare lotacao int;
    
    select Capacidade into v_Capacidade
    from EstacaoMobilidade
    where ID_Estacao = new.ID_Estacao; 
    
    select count(Veiculo.ID_Veiculo) into lotacao
    from Veiculo
	where ID_Estacao = new.ID_Estacao; 

	if lotacao >= v_Capacidade then
		Signal Sqlstate '45000'
			set Message_text = "Erro! O estacionamento está cheio";
	end if;
end$$
delimiter ;

-- trigger 15
delimiter $$
create trigger trg_CalculaDadosViagem
before insert on Viagem
for each row
begin
	declare v_Minutos INT;
    
    if new.DataHoraFimEfetiva is not null and new.DataHoraInicioEfetiva is not null then
    -- fazem o mesmo so muda que a duracao e para a tabela e o v_minutos e para os calculos
    -- o time diff retorn em time e o timestampdiff em int
		set new.Duracao = TIMEDIFF(new.DataHoraFimEfetiva, new.DataHoraInicioEfetiva);
		set v_Minutos = Timestampdiff(minute,new.DataHoraInicioEfetiva, new.DataHoraFimEfetiva);
        
        -- 1€ + 0.15€ por minuto
        if new.CustoFinal is null then
        set new.CustoFinal = 1.00 + (v_Minutos * 0.15);
			-- 0.12 kg de CO2
			set new.CO2Evitado = new.DistanciaPercorrida * 0.12;
        end if;
    end if;
end$$
delimiter ;

-- trigger 16
delimiter $$
create trigger trg_SincronizaGPSVeiculo
before insert on Veiculo
for each row
begin
    declare v_Lat decimal(9,6);
    declare v_Long decimal(9,6);

    if new.ID_Estacao is not null then
        
        select Latitude, Longitude into v_Lat, v_Long
        from EstacaoMobilidade
        where ID_Estacao = new.ID_Estacao;

        set new.LatitudeAtual = v_Lat;
        set new.LongitudeAtual = v_Long;
        
    end if;
end $$
delimiter ;

-- trigger 17
delimiter $$
create trigger trg_ValidaDatasPrograma
before insert on ProgramaSustentavel
for each row
begin
	if	new.DataFim is not null and new.DataInicio is not null then
		if new.DataFim < new.DataInicio then
			Signal Sqlstate '45000'
				set Message_text = "Erro! O programa não pode terminar antes de começar.";
		end if;
    end if;
end$$
delimiter ;

-- trigger 18
delimiter $$
create trigger trg_GamificacaoAutomatica
before update on Participacao
for each row
begin
    declare v_MaxPontos decimal(5,2);

    select PontuacaoMaxima into v_MaxPontos
    from ProgramaSustentavel
    where ID_Programa = new.ID_Programa;

    if new.PontosObtidos > v_MaxPontos then
        set new.PontosObtidos = v_MaxPontos;
    end if;

    if new.PontosObtidos >= v_MaxPontos and old.StatusParticipacao != 'concluido' THEN
        set new.StatusParticipacao = 'concluido';
        set new.DataConclusao = CURRENT_DATE();
    end if;
end $$

delimiter ;

-- trigger 19
delimiter $$
create trigger trg_ValidaRecompensa
before insert on Recompensa
for each row
begin
	if	new.DataValidade is not null then
		if new.DataValidade < current_date() then
			Signal Sqlstate '45000'
				set Message_text = "Erro! A recompensa ja expirou.";
		end if;
    end if;
end$$
delimiter ;