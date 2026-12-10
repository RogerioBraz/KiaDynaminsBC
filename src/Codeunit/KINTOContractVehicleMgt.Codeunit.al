codeunit 50332 "KINTO Contract Vehicle Mgt"
{
    // Regras do "vehicle contract" (D4/D5) aplicadas LINHA A LINHA.
    // Antes de 1.2.1.5 essas regras viviam na cabeca do contrato, o que
    // so funcionava porque havia 1 veiculo por contrato.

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
        Contract."Termination Date" := TermDate;
        Contract."Termination Type" := TermType;
        Contract.Modify(true);
    end;

    // ============================================================
    // MIGRACAO: cada contrato existente (1:1) ganha a sua linha
    // ============================================================
    procedure MigrateExistingContracts(): Integer
    var
        Contract: Record "KINTO Vehicle Contract";
        Line: Record "KINTO Contract Vehicle Line";
        Created: Integer;
    begin
        Contract.Reset();
        Contract.SetRange("Vehicle No.", Contract."Vehicle No.");
        if Contract.FindSet() then
            repeat
                if Contract."Vehicle No." = '' then
                    continue;
                Line.Reset();
                Line.SetRange("Contract No.", Contract."Contract No.");
                if not Line.IsEmpty() then
                    continue;   // ja migrado

                Line.Init();
                Line."Contract No." := Contract."Contract No.";
                Line."Vehicle No." := Contract."Vehicle No.";
                Line."Fixed Asset No." := Contract."Fixed Asset No.";
                Line."Start Date" := Contract."Start Date";
                Line."Original End Date" := Contract."Original End Date";
                Line."Current End Date" := Contract."Current End Date";
                Line."Contract Term (Months)" := Contract."Contract Term (Months)";
                Line."Line Status" := Contract.Status;
                Line."Termination Date" := Contract."Termination Date";
                Line."Termination Type" := Contract."Termination Type";
                Line."Monthly Rent" := Contract."Monthly Rent";
                Line."Total Monthly Fee" := Contract."Total Monthly Fee";
                Line."Monthly Mileage (km)" := Contract."Monthly Mileage (km)";
                Line."Retention Fee Indicated" := Contract."Retention Fee Indicated";
                Line."Cost Center Code" := Contract."Cost Center Code";
                Line."Extension Count" := Contract."Extension Count";
                Line."Migration Source" := true;
                Line.Insert(true);
                Created += 1;
            until Contract.Next() = 0;
        exit(Created);
    end;

    var
        AlreadyActiveErr: Label 'Vehicle %1 is already active in this contract.';
        VehicleInUseErr: Label 'Vehicle %1 is already in an active contract (%2).';
        ExtDatePastErr: Label 'The new end date (%1) cannot be earlier than today.', Comment = '%1 = date';
        ExtDateBeforeStartErr: Label 'The new end date (%1) cannot be earlier than the contract start (%2).';
        ExtDateNotLaterErr: Label 'The new end date (%1) must be later than the current end date (%2).';
        TermBeforeStartErr: Label 'The termination date (%1) cannot be earlier than the start date (%2).';
        AmendmentRequiredMsg: Label 'Vehicle %1 extended by %2 days in total. Above %3 days it requires a signed amendment (D4 RN-024).';
}
