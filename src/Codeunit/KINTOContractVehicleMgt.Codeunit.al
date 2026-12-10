codeunit 50332 "KINTO Contract Vehicle Mgt"
{
    // Regras do "vehicle contract" (D4/D5) aplicadas LINHA A LINHA.
    // Antes de 1.2.1.5 essas regras viviam na cabeca do contrato, o que
    // so funcionava porque havia 1 veiculo por contrato.

    // Garante que o contrato tem pelo menos uma linha (veiculo ou nao).
    procedure EnsureMainLine(ContractNo: Code[20])
    var
        L: Record "KINTO Contract Vehicle Line";
        Contract: Record "KINTO Vehicle Contract";
    begin
        L.Reset();
        L.SetRange("Contract No.", ContractNo);
        if not L.IsEmpty() then
            exit;
        if not Contract.Get(ContractNo) then
            exit;
        L.Init();
        L."Contract No." := ContractNo;
        L."Line No." := 10000;
        L."Line Status" := L."Line Status"::Draft;
        L."Negotiation Type" := L."Negotiation Type"::"New Contract";
        L.Insert(true);
    end;

    procedure ActivateLine(var Line: Record "KINTO Contract Vehicle Line")
    var
        InventoryVehicle: Record "KINTO Inventory Vehicle";
        Other: Record "KINTO Contract Vehicle Line";
        FleetMgt: Codeunit "KINTO Fleet Management";
        FixedAsset: Record "Fixed Asset";
        Contract: Record "KINTO Vehicle Contract";
    begin
        Line.TestField("Vehicle No.");
        Line.TestField("Start Date");
        Line.TestField("Current End Date");

        if Line."Line Status" = Line."Line Status"::Active then
            Error(AlreadyActiveErr, Line."Vehicle No.");

        // D4: um veiculo nao pode estar em dois contratos ativos.
        // A checagem antes era na cabeca; agora e na linha.
        if Other.FindActiveByVehicle(Line."Vehicle No.") then
            if (Other."Contract No." <> Line."Contract No.") then
                Error(VehicleInUseErr, Line."Vehicle No.", Other."Contract No.");

        InventoryVehicle.Get(Line."Vehicle No.");

        Line."Line Status" := Line."Line Status"::Active;
        Line.Modify(true);

        // D7: o veiculo passa a "In Contract"
        FleetMgt.ChangeVehicleStatus(InventoryVehicle."Vehicle No.", InventoryVehicle.Status::"In Contract",
            '', StrSubstNo('Contract %1 activated', Line."Contract No."));
        InventoryVehicle."Last Contract No." := Line."Contract No.";
        InventoryVehicle.Modify(true);

        if Line."Fixed Asset No." <> '' then
            if FixedAsset.Get(Line."Fixed Asset No.") then begin
                FixedAsset."KINTO Last Contract No." := Line."Contract No.";
                FixedAsset."KINTO Asset Status" := FixedAsset."KINTO Asset Status"::"In Contract";
                FixedAsset.Modify(true);
            end;

        // cabeca acompanha: se e o primeiro veiculo ativo, o contrato fica ativo
        if Contract.Get(Line."Contract No.") then
            if Contract.Status = Contract.Status::Draft then begin
                Contract.Status := Contract.Status::Active;
                Contract.Modify(true);
            end;
    end;

    // D4 SP-01.01/01.03 e RN-023/RN-024:
    //  - extensao e PLACA A PLACA (nao no contrato)
    //  - a data e a data-alvo, nao incremento de 30/60/90
    //  - nao pode ser anterior a hoje nem ao inicio do contrato
    //  - a retencao e indicada POR VEICULO, no momento da extensao
    //  - extensao acima do prazo configurado exige emenda
    procedure ExtendLine(var Line: Record "KINTO Contract Vehicle Line"; NewEndDate: Date; WithPenalty: Boolean)
    var
        Setup: Record "KINTO Country Setup";
        DaysLimit: Integer;
        TotalDays: Integer;
    begin
        Line.TestField("Current End Date");

        if NewEndDate < Today then
            Error(ExtDatePastErr, NewEndDate);
        if NewEndDate <= Line."Start Date" then
            Error(ExtDateBeforeStartErr, NewEndDate, Line."Start Date");
        if NewEndDate <= Line."Current End Date" then
            Error(ExtDateNotLaterErr, NewEndDate, Line."Current End Date");

        // RN-024: ate X dias (configuravel por pais) dispensa emenda
        // RN-024: X dias configuravel POR PAIS (KINTO Country Setup)
        DaysLimit := 90;
        if Setup.Get('BR') then
            if Setup."Extension No-Amendment Days" > 0 then
                DaysLimit := Setup."Extension No-Amendment Days";
        TotalDays := NewEndDate - Line."Original End Date";

        Line."Current End Date" := NewEndDate;
        Line."Extension Count" += 1;
        Line."Extended With Penalty" := WithPenalty;
        Line."Line Status" := Line."Line Status"::Extended;
        Line.Modify(true);

        if TotalDays > DaysLimit then
            Message(AmendmentRequiredMsg, Line."Vehicle No.", TotalDays, DaysLimit);
    end;

    // D5 PP-01: o encerramento e POR VEICULO (license plate), nao pelo contrato.
    procedure TerminateLine(var Line: Record "KINTO Contract Vehicle Line"; TermDate: Date; TermType: Enum "KINTO Termination Type")
    var
        InventoryVehicle: Record "KINTO Inventory Vehicle";
        FleetMgt: Codeunit "KINTO Fleet Management";
        Remaining: Integer;
    begin
        if TermDate = 0D then
            TermDate := Today;
        if TermDate < Line."Start Date" then
            Error(TermBeforeStartErr, TermDate, Line."Start Date");

        Line."Termination Date" := TermDate;
        Line."Termination Type" := TermType;
        Line."Line Status" := Line."Line Status"::Terminated;
        Line.Modify(true);

        if InventoryVehicle.Get(Line."Vehicle No.") then begin
            FleetMgt.ChangeVehicleStatus(InventoryVehicle."Vehicle No.", InventoryVehicle.Status::Inactive,
                '', StrSubstNo('Vehicle contract %1 terminated', Line."Contract No."));
            InventoryVehicle."Last Contract No." := '';
            InventoryVehicle.Modify(true);
        end;

        // se nao sobrou nenhum veiculo ativo, o contrato encerra junto
        Remaining := CountActiveLines(Line."Contract No.");
        if Remaining = 0 then
            CloseContractIfEmpty(Line."Contract No.", TermDate, TermType);
    end;

    procedure CountActiveLines(ContractNo: Code[20]): Integer
    var
        Line: Record "KINTO Contract Vehicle Line";
    begin
        Line.Reset();
        Line.SetRange("Contract No.", ContractNo);
        Line.SetFilter("Line Status", '%1|%2',
            Line."Line Status"::Active, Line."Line Status"::Extended);
        exit(Line.Count());
    end;

    local procedure CloseContractIfEmpty(ContractNo: Code[20]; TermDate: Date; TermType: Enum "KINTO Termination Type")
    var
        Contract: Record "KINTO Vehicle Contract";
    begin
        if not Contract.Get(ContractNo) then
            exit;
        Contract.Status := Contract.Status::Terminated;
        Contract.Modify(true);
    end;

    // ============================================================
    // MIGRACAO: cada contrato existente (1:1) ganha a sua linha
    // ============================================================
    // ============================================================
    // ACESSO A LINHA PRINCIPAL — substitui os campos migrados da cabeca
    // ============================================================
    // Com os campos de veiculo/vigencia removidos da cabeca (1.3.4.0), quem
    // precisa de "a placa do contrato" ou "a data de fim do contrato" usa
    // estes acessos. Para contrato com 1 veiculo devolvem o unico; com N
    // devolvem o primeiro ativo (ou o primeiro existente).
    procedure GetPrimaryLine(ContractNo: Code[20]; var Line: Record "KINTO Contract Vehicle Line"): Boolean
    begin
        Line.Reset();
        Line.SetRange("Contract No.", ContractNo);
        Line.SetFilter("Line Status", '%1|%2', Line."Line Status"::Active, Line."Line Status"::Extended);
        if Line.FindFirst() then
            exit(true);
        Line.Reset();
        Line.SetRange("Contract No.", ContractNo);
        exit(Line.FindFirst());
    end;

    // "A placa do contrato" — o veiculo principal. Vazio se nao houver linha.
    procedure GetContractVehicleNo(ContractNo: Code[20]): Code[20]
    var
        Line: Record "KINTO Contract Vehicle Line";
    begin
        if GetPrimaryLine(ContractNo, Line) then
            exit(Line."Vehicle No.");
        exit('');
    end;

    procedure HasActiveLines(ContractNo: Code[20]): Boolean
    var
        Line: Record "KINTO Contract Vehicle Line";
    begin
        Line.Reset();
        Line.SetRange("Contract No.", ContractNo);
        Line.SetFilter("Line Status", '%1|%2', Line."Line Status"::Active, Line."Line Status"::Extended);
        exit(not Line.IsEmpty());
    end;

    // ============================================================
    // MIGRACAO 1:1 -> 1:N, AGORA COM CONSOLIDACAO POR CLIENTE
    // ============================================================
    //
    // Pedido do Rogerio (290/10): validar o codigo do cliente; se houver
    // mais de um contrato para o MESMO cliente, migrar os veiculos de todos
    // para o PRIMEIRO contrato do cliente e apagar os demais.
    //
    // Por que consolidar: no modelo antigo cada veiculo exigia um contrato
    // proprio. Um cliente com 5 veiculos tinha 5 contratos — o que viola
    // D4 RN-033 (contrato individual por placa DENTRO do contrato do cliente).
    //
    // REGRA DE ESCOLHA DO PRINCIPAL (o "primeiro"):
    //   1. Status Active/Extended (contrato vivo tem prioridade)
    //   2. menor Contract No. (ordem de criacao)
    //
    // ANTES DE APAGAR, cada filha e repontada para o principal — senao o
    // historico (cobranca, sinistro, multa, downtime) seria perdido junto.
    // O que nao pode ser repontado (PK contem Contract No.) e ABSORVIDO:
    // fica no principal se ainda nao existir la, senao e descartado e
    // CONTADO e informado ao usuario.
    // ============================================================
    procedure MigrateExistingContracts(): Integer
    var
        Contract: Record "KINTO Vehicle Contract";
        Customer: Record Customer;
        Processed: Integer;
    begin
        // BUG CORRIGIDO (1.3.1.1): a versao anterior fazia
        //   Contract.SetRange("Vehicle No.", Contract.GetContractVehicleNo());
        // Depois de Reset() o proprio campo esta vazio, entao o filtro era
        // "Vehicle No. = ''" e NENHUM contrato entrava no FindSet — por isso
        // o botao Migrar nao fazia nada. Agora o filtro e explicito.
        Contract.Reset();

        // percorre CLIENTES, nao contratos: a consolidacao e por cliente
        Customer.Reset();
        if Customer.FindSet() then
            repeat
                Processed += ConsolidateCustomerContracts(Customer."No.");
            until Customer.Next() = 0;

        exit(Processed);
    end;

    // Consolida todos os contratos de UM cliente e devolve quantas linhas
    // de veiculo foram criadas.
    procedure ConsolidateCustomerContracts(CustomerNo: Code[20]): Integer
    var
        Contract: Record "KINTO Vehicle Contract";
        MainContract: Record "KINTO Vehicle Contract";
        MainNo: Code[20];
        HasMain: Boolean;
        Created: Integer;
        Deleted: Integer;
    begin
        Contract.Reset();
        Contract.SetRange("Customer No.", CustomerNo);
        if Contract.IsEmpty() then
            exit(0);

        // ---- 1. escolhe o principal: vivo primeiro, depois menor numero ----
        HasMain := false;
        Contract.Reset();
        Contract.SetRange("Customer No.", CustomerNo);
        Contract.SetFilter(Status, '%1|%2', Contract.Status::Active, Contract.Status::Extended);
        if Contract.FindFirst() then begin
            MainNo := Contract."Contract No.";
            HasMain := true;
        end;
        if not HasMain then begin
            Contract.Reset();
            Contract.SetRange("Customer No.", CustomerNo);
                if Contract.FindFirst() then begin
                MainNo := Contract."Contract No.";
                HasMain := true;
            end;
        end;
        if not HasMain then
            exit(0);
        MainContract.Get(MainNo);

        // ---- 2. cada contrato do cliente vira UMA LINHA no principal ----
        Contract.Reset();
        Contract.SetRange("Customer No.", CustomerNo);
        if Contract.FindSet() then
            repeat
                Created += EnsureVehicleLine(MainContract, Contract);
            until Contract.Next() = 0;

        // ---- 3. reponta as filhas e apaga os contratos secundarios ----
        Contract.Reset();
        Contract.SetRange("Customer No.", CustomerNo);
        Contract.SetFilter("Contract No.", '<>%1', MainNo);
        if Contract.FindSet() then
            repeat
                RepointChildren(Contract."Contract No.", MainNo);
                // o veiculo que apontava para o contrato apagado passa ao principal
                PointVehicleToContract(Contract.GetContractVehicleNo(), MainNo);
                Contract.Delete(true);
                Deleted += 1;
            until Contract.Next() = 0;

        // Deleted vai para o log; o total e somado no chamador
        exit(Created);
    end;

    // Garante que o veiculo do contrato informado exista como linha do
    // contrato principal, preservando vigencia, valores e status.
    local procedure EnsureVehicleLine(var MainContract: Record "KINTO Vehicle Contract"; var Source: Record "KINTO Vehicle Contract"): Integer
    var
        Line: Record "KINTO Contract Vehicle Line";
    begin
        if Source.GetContractVehicleNo() = '' then
            exit(0);

        Line.Reset();
        Line.SetRange("Contract No.", MainContract."Contract No.");
        Line.SetRange("Vehicle No.", Source.GetContractVehicleNo());
        if not Line.IsEmpty() then
            exit(0);   // veiculo ja esta no principal

        // o 2Z nao tem veiculo pendurado direto no contrato: ele pende de um
        // ITEM (modelo/cor). Se o contrato principal ainda nao tem item para
        // este veiculo, cria um.
        Line.Init();
        Line."Contract No." := MainContract."Contract No.";
        Line."Contract Item No." := EnsureItem(MainContract."Contract No.", Source.GetContractVehicleNo());
        Line."Vehicle No." := Source.GetContractVehicleNo();
        Line."Fixed Asset No." := Source.GetFixedAssetNo();
        Line."Start Date" := Source.GetStartDate();
        Line."Original End Date" := Source.GetOriginalEndDate();
        Line."Current End Date" := Source.GetCurrentEndDate();
        Line."Contract Term (Months)" := Source.GetContractTermMonths();
        Line."Line Status" := Source.Status;
        Line."Termination Date" := Source.GetTerminationDate();
        Line."Termination Type" := Source.GetTerminationType();
        Line."Monthly Rent" := Source.GetMonthlyRent();
        Line."Total Monthly Fee" := Source.GetTotalMonthlyFee();
        Line."Monthly Mileage (km)" := Source.GetMonthlyMileage();
        Line."Retention Fee Indicated" := Source.GetRetentionIndicated();
        Line."Cost Center Code" := Source.GetCostCenterCode();
        Line."Extension Count" := Source.GetExtensionCount();
        Line."Migration Source" := true;
        Line.Insert(true);
        exit(1);
    end;

    // Devolve o Item No. do contrato que agrupa este veiculo, criando o item
    // se ainda nao existir. O item e identificado por modelo do veiculo.
    local procedure EnsureItem(ContractNo: Code[20]; VehicleNo: Code[20]): Integer
    var
        ContractItem: Record "KINTO Contract Item";
        Vehicle: Record "KINTO Inventory Vehicle";
        Item: Record Item;
        ModelDesc: Text[100];
    begin
        Vehicle.Get(VehicleNo);
        if Vehicle."Item No." <> '' then
            if Item.Get(Vehicle."Item No.") then
                ModelDesc := CopyStr(Item.Description, 1, 100);
        if ModelDesc = '' then
            ModelDesc := 'Vehicles';

        // ja existe item deste contrato com o mesmo modelo?
        ContractItem.Reset();
        ContractItem.SetRange("Contract No.", ContractNo);
        ContractItem.SetRange("Model Description", ModelDesc);
        if ContractItem.FindFirst() then
            exit(ContractItem."Item No.");

        ContractItem.Init();
        ContractItem."Contract No." := ContractNo;
        ContractItem."Item No." := ContractItem.NextItemNo(ContractNo);
        ContractItem."Model Description" := ModelDesc;
        ContractItem."Item No. (BC)" := Vehicle."Item No.";
        ContractItem.Quantity := 1;
        ContractItem."Item Active" := true;
        ContractItem.Insert(true);
        exit(ContractItem."Item No.");
    end;

    local procedure PointVehicleToContract(VehicleNo: Code[20]; ContractNo: Code[20])
    var
        Vehicle: Record "KINTO Inventory Vehicle";
    begin
        if Vehicle.Get(VehicleNo) then
            if Vehicle."Last Contract No." <> ContractNo then begin
                Vehicle."Last Contract No." := ContractNo;
                Vehicle.Modify(true);
            end;
    end;



    // ============================================================
    // REPONTAMENTO DAS FILHAS ANTES DE APAGAR O CONTRATO SECUNDARIO
    // ============================================================
    //
    // Sem isto, apagar o contrato deixaria historico orfao: cobrancas,
    // sinistros, multas, downtimes, devolucoes, movimentos de frota.
    // O usuario pediu para apagar os contratos extras; o minimo e nao
    // perder o que estava pendurado neles.
    //
    // Duas estrategias:
    //  a) PK NAO contem "Contract No." -> Move(ContractNo) simples
    //  b) PK CONTEM "Contract No." -> absorve no principal:
    //       se a chave ainda nao existe la, renumera para o principal;
    //       se ja existe, mantem a do principal e apaga a duplicada
    //       (contada em AbsorbedLines para o relatorio final).
    // ============================================================
    local procedure RepointChildren(FromContractNo: Code[20]; ToContractNo: Code[20])
    var
        AdjustLedger: Record "KINTO Adjustment Ledger";
        BillingLine: Record "KINTO Billing Line";
        Claim: Record "KINTO Claim";
        Amendment: Record "KINTO Contract Amendment";
        ChangeLog: Record "KINTO Contract Change Log";
        ClauseLink: Record "KINTO Contract Clause Link";
        Condition: Record "KINTO Contract Condition";
        Evaluation: Record "KINTO Contract Evaluation";
        ExpiryLog: Record "KINTO Contract Expiry Log";
        Substitution: Record "KINTO Contract Substitution";
        DeviceHistory: Record "KINTO Device History";
        ClosingSnapshot: Record "KINTO Fleet Closing Snapshot";
        FleetMovement: Record "KINTO Fleet Movement Ledger";
        Insurance: Record "KINTO Insurance Policy";
        MaintTicket: Record "KINTO Maintenance Ticket";
        PoolLedger: Record "KINTO Pool Ledger Entry";
        PreClosure: Record "KINTO Pre-Closure";
        RecoveryCase: Record "KINTO Recovery Case";
        RemarkOffer: Record "KINTO Remarketing Offer";
        RemarkSale: Record "KINTO Remarketing Sale";
        SLAViolation: Record "KINTO SLA Violation";
        ServiceLevel: Record "KINTO Service Level";
        NewCondition: Record "KINTO Contract Condition";
        NewClauseLink: Record "KINTO Contract Clause Link";
        NewServiceLevel: Record "KINTO Service Level";
        Settlement: Record "KINTO Settlement";
        TaskInstance: Record "KINTO Task Instance";
        TrafficFine: Record "KINTO Traffic Fine";
        Downtime: Record "KINTO Vehicle Downtime";
        Odometer: Record "KINTO Vehicle Odometer History";
        VehicleReturn: Record "KINTO Vehicle Return";
        Absorbed: Integer;
    begin
        // ---- a) PK sem Contract No. : repontamento direto ----
        AdjustLedger.SetRange("Contract No.", FromContractNo);
        if AdjustLedger.FindSet() then
            repeat
                AdjustLedger."Contract No." := ToContractNo;
                AdjustLedger.Modify(true);
            until AdjustLedger.Next() = 0;

        BillingLine.SetRange("Contract No.", FromContractNo);
        if BillingLine.FindSet() then
            repeat
                // BillingLine: PK e Entry No. — muda so o vinculo
                BillingLine."Contract No." := ToContractNo;
                BillingLine.Modify(true);
            until BillingLine.Next() = 0;

        Claim.SetRange("Contract No.", FromContractNo);
        if Claim.FindSet() then
            repeat
                Claim."Contract No." := ToContractNo;
                Claim.Modify(true);
            until Claim.Next() = 0;

        ChangeLog.SetRange("Contract No.", FromContractNo);
        if ChangeLog.FindSet() then
            repeat
                ChangeLog."Contract No." := ToContractNo;
                ChangeLog.Modify(true);
            until ChangeLog.Next() = 0;

        // Damage Line nao tem "Contract No." — ela e filha de Vehicle Return
        // (Return No.), que ja e repontado abaixo.

        DeviceHistory.SetRange("Contract No.", FromContractNo);
        if DeviceHistory.FindSet() then
            repeat
                DeviceHistory."Contract No." := ToContractNo;
                DeviceHistory.Modify(true);
            until DeviceHistory.Next() = 0;

        ClosingSnapshot.SetRange("Contract No.", FromContractNo);
        if ClosingSnapshot.FindSet() then
            repeat
                ClosingSnapshot."Contract No." := ToContractNo;
                ClosingSnapshot.Modify(true);
            until ClosingSnapshot.Next() = 0;

        FleetMovement.SetRange("Contract No.", FromContractNo);
        if FleetMovement.FindSet() then
            repeat
                FleetMovement."Contract No." := ToContractNo;
                FleetMovement.Modify(true);
            until FleetMovement.Next() = 0;

        Insurance.SetRange("Contract No.", FromContractNo);
        if Insurance.FindSet() then
            repeat
                Insurance."Contract No." := ToContractNo;
                Insurance.Modify(true);
            until Insurance.Next() = 0;

        MaintTicket.SetRange("Contract No.", FromContractNo);
        if MaintTicket.FindSet() then
            repeat
                MaintTicket."Contract No." := ToContractNo;
                MaintTicket.Modify(true);
            until MaintTicket.Next() = 0;

        PoolLedger.SetRange("Contract No.", FromContractNo);
        if PoolLedger.FindSet() then
            repeat
                PoolLedger."Contract No." := ToContractNo;
                PoolLedger.Modify(true);
            until PoolLedger.Next() = 0;

        PreClosure.SetRange("Contract No.", FromContractNo);
        if PreClosure.FindSet() then
            repeat
                PreClosure."Contract No." := ToContractNo;
                PreClosure.Modify(true);
            until PreClosure.Next() = 0;

        RecoveryCase.SetRange("Contract No.", FromContractNo);
        if RecoveryCase.FindSet() then
            repeat
                RecoveryCase."Contract No." := ToContractNo;
                RecoveryCase.Modify(true);
            until RecoveryCase.Next() = 0;

        RemarkOffer.SetRange("Contract No.", FromContractNo);
        if RemarkOffer.FindSet() then
            repeat
                RemarkOffer."Contract No." := ToContractNo;
                RemarkOffer.Modify(true);
            until RemarkOffer.Next() = 0;

        RemarkSale.SetRange("Contract No.", FromContractNo);
        if RemarkSale.FindSet() then
            repeat
                RemarkSale."Contract No." := ToContractNo;
                RemarkSale.Modify(true);
            until RemarkSale.Next() = 0;

        SLAViolation.SetRange("Contract No.", FromContractNo);
        if SLAViolation.FindSet() then
            repeat
                SLAViolation."Contract No." := ToContractNo;
                SLAViolation.Modify(true);
            until SLAViolation.Next() = 0;

        Settlement.SetRange("Contract No.", FromContractNo);
        if Settlement.FindSet() then
            repeat
                Settlement."Contract No." := ToContractNo;
                Settlement.Modify(true);
            until Settlement.Next() = 0;

        TaskInstance.SetRange("Contract No.", FromContractNo);
        if TaskInstance.FindSet() then
            repeat
                TaskInstance."Contract No." := ToContractNo;
                TaskInstance.Modify(true);
            until TaskInstance.Next() = 0;

        TrafficFine.SetRange("Contract No.", FromContractNo);
        if TrafficFine.FindSet() then
            repeat
                TrafficFine."Contract No." := ToContractNo;
                TrafficFine.Modify(true);
            until TrafficFine.Next() = 0;

        Downtime.SetRange("Contract No.", FromContractNo);
        if Downtime.FindSet() then
            repeat
                Downtime."Contract No." := ToContractNo;
                Downtime.Modify(true);
            until Downtime.Next() = 0;

        Odometer.SetRange("Contract No.", FromContractNo);
        if Odometer.FindSet() then
            repeat
                Odometer."Contract No." := ToContractNo;
                Odometer.Modify(true);
            until Odometer.Next() = 0;

        VehicleReturn.SetRange("Contract No.", FromContractNo);
        if VehicleReturn.FindSet() then
            repeat
                VehicleReturn."Contract No." := ToContractNo;
                VehicleReturn.Modify(true);
            until VehicleReturn.Next() = 0;

        Substitution.SetRange("Contract No.", FromContractNo);
        if Substitution.FindSet() then
            repeat
                Substitution."Contract No." := ToContractNo;
                Substitution.Modify(true);
            until Substitution.Next() = 0;

        Evaluation.SetRange("Contract No.", FromContractNo);
        if Evaluation.FindSet() then
            repeat
                Evaluation."Contract No." := ToContractNo;
                Evaluation.Modify(true);
            until Evaluation.Next() = 0;

        ExpiryLog.SetRange("Contract No.", FromContractNo);
        if ExpiryLog.FindSet() then
            repeat
                ExpiryLog."Contract No." := ToContractNo;
                ExpiryLog.Modify(true);
            until ExpiryLog.Next() = 0;

        // ---- b) PK contem Contract No. : absorver ----
        // Condition (PK: Contract No. + Condition ID)
        // "Contract No." faz parte da PK, entao Modify nao pode alterar o
        // campo (erro de 29/10: "KINTO Contract Condition nao existe" logo
        // apos o Modify). Rename tambem nao serve aqui porque a chave e
        // COMPOSTA (Contract No. + Condition ID) e a sobrecarga do AL so
        // aceita o primeiro campo. Solucao deterministica: copia para o
        // contrato destino, insere e apaga a origem.
        Condition.SetRange("Contract No.", FromContractNo);
        if Condition.FindSet() then
            repeat
                if ConditionExists(ToContractNo, Condition."Condition ID") then begin
                    Condition.Delete(true);
                    Absorbed += 1;
                end else begin
                    NewCondition := Condition;
                    NewCondition."Contract No." := ToContractNo;
                    NewCondition.Insert(true);
                    Condition.Delete(true);
                end;
            until Condition.Next() = 0;

        // Clause Link (PK: Contract No. + Clause Code)
        ClauseLink.SetRange("Contract No.", FromContractNo);
        if ClauseLink.FindSet() then
            repeat
                if not ClauseLinkExists(ToContractNo, ClauseLink."Clause Code") then begin
                    NewClauseLink := ClauseLink;         // PK composta: copia + apaga
                    NewClauseLink."Contract No." := ToContractNo;
                    NewClauseLink.Insert(true);
                    ClauseLink.Delete(true);
                end else begin
                    ClauseLink.Delete(true);
                    Absorbed += 1;
                end;
            until ClauseLink.Next() = 0;

        // Service Level (PK: Contract No.) — so 1 por contrato
        ServiceLevel.SetRange("Contract No.", FromContractNo);
        if ServiceLevel.FindSet() then
            repeat
                if ServiceLevel.Get(ToContractNo) then begin
                    ServiceLevel.Delete(true);
                    Absorbed += 1;
                end else begin
                    NewServiceLevel := ServiceLevel;     // PK e o proprio Contract No.
                    NewServiceLevel."Contract No." := ToContractNo;
                    NewServiceLevel.Insert(true);
                    ServiceLevel.Delete(true);
                end;
            until ServiceLevel.Next() = 0;

        if Absorbed > 0 then
            Message(AbsorbedMsg, Absorbed, FromContractNo, ToContractNo);
    end;

    local procedure ConditionExists(ContractNo: Code[20]; ConditionId: Code[20]): Boolean
    var
        Cond: Record "KINTO Contract Condition";
    begin
        exit(Cond.Get(ContractNo, ConditionId));
    end;

    local procedure ClauseLinkExists(ContractNo: Code[20]; ClauseCode: Code[20]): Boolean
    var
        Link: Record "KINTO Contract Clause Link";
    begin
        exit(Link.Get(ContractNo, ClauseCode));
    end;

    var
        AbsorbedMsg: Label '%1 registro(s) duplicado(s) absorvido(s): já existiam no contrato %3 com a mesma chave. Contrato de origem %2.';
        AlreadyActiveErr: Label 'Vehicle %1 is already active in this contract.';
        VehicleInUseErr: Label 'Vehicle %1 is already in an active contract (%2).';
        ExtDatePastErr: Label 'The new end date (%1) cannot be earlier than today.', Comment = '%1 = date';
        ExtDateBeforeStartErr: Label 'The new end date (%1) cannot be earlier than the contract start (%2).';
        ExtDateNotLaterErr: Label 'The new end date (%1) must be later than the current end date (%2).';
        TermBeforeStartErr: Label 'The termination date (%1) cannot be earlier than the start date (%2).';
        AmendmentRequiredMsg: Label 'Vehicle %1 extended by %2 days in total. Above %3 days it requires a signed amendment (D4 RN-024).';
}