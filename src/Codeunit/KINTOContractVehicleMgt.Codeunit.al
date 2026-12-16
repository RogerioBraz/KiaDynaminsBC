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
    /// <summary>
    /// A data de extensao e valida? Mesma regra que ExtendLine aplica, exposta
    /// para a suite de testes verificar sem disparar o erro (AL nao tem try/catch).
    /// </summary>
    procedure IsExtensionDateValid(var Line: Record "KINTO Contract Vehicle Line"; NewEndDate: Date): Boolean
    begin
        if NewEndDate < Today then
            exit(false);
        if NewEndDate <= Line."Start Date" then
            exit(false);
        if NewEndDate <= Line."Current End Date" then
            exit(false);
        exit(true);
    end;

    procedure ExtendLine(var Line: Record "KINTO Contract Vehicle Line"; NewEndDate: Date; WithPenalty: Boolean)
    var
        Setup: Record "KINTO Country Setup";
        DaysLimit: Integer;
        TotalDays: Integer;
    begin
        Line.TestField("Current End Date");

        if not IsExtensionDateValid(Line, NewEndDate) then begin
            if NewEndDate < Today then
                Error(ExtDatePastErr, NewEndDate);
            if NewEndDate <= Line."Start Date" then
                Error(ExtDateBeforeStartErr, NewEndDate, Line."Start Date");
            Error(ExtDateNotLaterErr, NewEndDate, Line."Current End Date");
        end;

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
    // Garante o ITEM (modelo/cor) do veiculo no contrato — 3o nivel do 2Z:
    // Contrato -> Item -> Linha do veiculo (placa).
    // Era exclusivo da migracao; agora o caminho normal tambem chama.
    procedure EnsureItem(ContractNo: Code[20]; VehicleNo: Code[20]): Integer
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