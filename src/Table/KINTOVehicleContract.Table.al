table 50200 "KINTO Vehicle Contract"
{
    Caption = 'KINTO Vehicle Contract';
    DataClassification = CustomerContent;
    LookupPageId = "KINTO Vehicle Contract List";
    DrillDownPageId = "KINTO Vehicle Contract Card";

    fields
    {
        field(1; "Contract No."; Code[20]) { Caption = 'Contract No.'; }
        field(2; "Customer No."; Code[20])
        {
            Caption = 'Customer No.';
            TableRelation = Customer;
        }
        field(3; "Customer Name"; Text[100])
        {
            Caption = 'Customer Name';
            FieldClass = FlowField;
            CalcFormula = lookup(Customer.Name where("No." = field("Customer No.")));
            Editable = false;
        }
        field(4; "Quote No."; Code[20])
        {
            Caption = 'Quote No.';
            TableRelation = "KINTO Quote Header";
        }
        field(5; "Country Code"; Code[10])
        {
            Caption = 'Country Code';
            TableRelation = "KINTO Country Setup";
        }
        field(6; "Currency Code"; Code[10])
        {
            Caption = 'Currency Code';
            TableRelation = Currency;
        }
        field(7; "Vehicle No."; Code[20])
        {
            ObsoleteState = Removed;
            ObsoleteReason = 'Moved to KINTO Contract Vehicle Line (1.3.4.0) - use the vehicle line.';
            Caption = 'Vehicle No.';
            TableRelation = "KINTO Inventory Vehicle";
        }
        field(8; "License Plate"; Text[20])
        {
            ObsoleteState = Removed;
            ObsoleteReason = 'Moved to KINTO Contract Vehicle Line (1.3.4.0) - use the vehicle line.';
            Caption = 'License Plate';
        }
        field(9; "Fixed Asset No."; Code[20])
        {
            ObsoleteState = Removed;
            ObsoleteReason = 'Moved to KINTO Contract Vehicle Line (1.3.4.0) - use the vehicle line.';
            Caption = 'Fixed Asset No.';
            TableRelation = "Fixed Asset";
        }
        field(10; Status; Enum "KINTO Contract Status") { Caption = 'Status'; }
        field(11; "Start Date"; Date)
        {
            ObsoleteState = Removed;
            ObsoleteReason = 'Moved to KINTO Contract Vehicle Line (1.3.4.0) - use the vehicle line.';
            Caption = 'Start Date';
        }
        field(12; "Original End Date"; Date)
        {
            ObsoleteState = Removed;
            ObsoleteReason = 'Moved to KINTO Contract Vehicle Line (1.3.4.0) - use the vehicle line.';
            Caption = 'Original End Date';
        }
        field(13; "Current End Date"; Date)
        {
            ObsoleteState = Removed;
            ObsoleteReason = 'Moved to KINTO Contract Vehicle Line (1.3.4.0) - use the vehicle line.';
            Caption = 'Current End Date';
        }
        field(14; "Termination Date"; Date)
        {
            ObsoleteState = Removed;
            ObsoleteReason = 'Moved to KINTO Contract Vehicle Line (1.3.4.0) - use the vehicle line.';
            Caption = 'Termination Date';
        }
        field(15; "Termination Type"; Enum "KINTO Termination Type")
        {
            ObsoleteState = Removed;
            ObsoleteReason = 'Moved to KINTO Contract Vehicle Line (1.3.4.0) - use the vehicle line.';
            Caption = 'Termination Type';
        }
        field(16; "Contract Term (Months)"; Integer)
        {
            ObsoleteState = Removed;
            ObsoleteReason = 'Moved to KINTO Contract Vehicle Line (1.3.4.0) - use the vehicle line.';
            Caption = 'Contract Term (months)';
        }
        field(17; "Monthly Rent"; Decimal)
        {
            ObsoleteState = Removed;
            ObsoleteReason = 'Moved to KINTO Contract Vehicle Line (1.3.4.0) - use the vehicle line.';
            Caption = 'Monthly Rent';
        }
        field(18; "Total Monthly Fee"; Decimal)
        {
            ObsoleteState = Removed;
            ObsoleteReason = 'Moved to KINTO Contract Vehicle Line (1.3.4.0) - use the vehicle line.';
            Caption = 'Total Monthly Fee';
            FieldClass = FlowField;
            CalcFormula = sum("KINTO Contract Condition"."Monthly Amount" where("Contract No." = field("Contract No."), Active = const(true)));
            Editable = false;
        }
        field(19; "Monthly Mileage (km)"; Decimal)
        {
            ObsoleteState = Removed;
            ObsoleteReason = 'Moved to KINTO Contract Vehicle Line (1.3.4.0) - use the vehicle line.';
            Caption = 'Monthly Mileage (km)';
        }
        field(20; "Cost Center Code"; Code[20])
        {
            ObsoleteState = Removed;
            ObsoleteReason = 'Moved to KINTO Contract Vehicle Line (1.3.4.0) - use the vehicle line.';
            Caption = 'Cost Center Code';
            TableRelation = "Dimension Value".Code where("Dimension Code" = field("Dimension Code"));
        }
        field(21; "Dimension Code"; Code[20])
        {
            Caption = 'Dimension Code';
            TableRelation = Dimension.Code;
            InitValue = 'COSTCENTER';
        }
        field(22; "High Risk"; Boolean) { Caption = 'High Risk'; }
        field(23; "Non-Operational"; Boolean) { Caption = 'Non-Operational'; }
        field(24; "Legal Proceeding"; Boolean) { Caption = 'Legal Proceeding'; }
        field(25; "Extension Count"; Integer)
        {
            ObsoleteState = Removed;
            ObsoleteReason = 'Moved to KINTO Contract Vehicle Line (1.3.4.0) - use the vehicle line.';
            Caption = 'Extension Count'; Editable = false;
        }
        field(26; "Amendment Count"; Integer) { Caption = 'Amendment Count'; Editable = false; }
        field(27; "Created By"; Code[50]) { Caption = 'Created By'; Editable = false; }
        field(28; "Created DateTime"; DateTime) { Caption = 'Created DateTime'; Editable = false; }
        field(29; "No. Series"; Code[20]) { Caption = 'No. Series'; TableRelation = "No. Series"; }
        field(30; "Billing Day"; Integer)
        {
            Caption = 'Billing Day';
            InitValue = 1;
            MinValue = 1;
            MaxValue = 28;
        }
        field(31; "Price Index Code"; Code[10])
        {
            Caption = 'Price Index Code';
            TableRelation = "KINTO Price Index";
        }
        field(32; "Index Frequency"; Enum "KINTO Inflation Frequency") { Caption = 'Index Frequency'; }
        field(33; "Index Cap %"; Decimal)
        {
            Caption = 'Index Cap %';
            DecimalPlaces = 0 : 5;
        }
        field(34; "Last Billing Month"; Date) { Caption = 'Last Billing Month'; Editable = false; }
        field(35; "Retention Fee Indicated"; Boolean)
        {
            ObsoleteState = Removed;
            ObsoleteReason = 'Moved to KINTO Contract Vehicle Line (1.3.4.0) - use the vehicle line.';
            Caption = 'Retention Fee Indicated';
        }
        field(36; "Payment Allowance Days"; Integer) { Caption = 'Payment Allowance (days)'; }
        field(37; "Retention Fee Amount"; Decimal) { Caption = 'Retention Fee Amount (monthly)'; DecimalPlaces = 2 : 2; }
        field(38; "Rescission Fee %"; Decimal)
        {
            Caption = 'Rescission Fee %';
            DecimalPlaces = 0 : 5;
            MaxValue = 100;
        }
        field(39; "Rescission Waiver Days"; Integer) { Caption = 'Rescission Waiver (days)'; MinValue = 0; }
        field(40; "Excess Km Price (up to 10%)"; Decimal)
        {
            Caption = 'Excess Km Price (up to 10%)';
            DecimalPlaces = 2 : 2;
        }
        // ---------------- TAXAS ADMINISTRATIVAS (2Z: 99% dos contratos) ----------------
        // Cobradas por evento. No 2Z aparecem em praticamente todo contrato.
        field(43; "Admin Fee Traffic Fine"; Decimal)
        {
            Caption = 'Admin Fee - Traffic Fine';
            DecimalPlaces = 2 : 2;
        }
        field(44; "Admin Fee Maintenance"; Decimal)
        {
            Caption = 'Admin Fee - Maintenance';
            DecimalPlaces = 2 : 2;
        }
        field(45; "Admin Fee Tire"; Decimal)
        {
            Caption = 'Admin Fee - Tire';
            DecimalPlaces = 2 : 2;
        }
        field(46; "Admin Fee Technical Reserve"; Decimal)
        {
            Caption = 'Admin Fee - Technical Reserve';
            DecimalPlaces = 2 : 2;
        }

        // ---------------- GESTORES (2Z: 100% dos contratos) ----------------
        field(47; "Commercial Manager"; Code[50])
        {
            Caption = 'Commercial Manager';
        }
        field(48; "Contract Manager"; Code[50])
        {
            Caption = 'Contract Manager';
        }
        field(49; "Billing Manager"; Code[50])
        {
            Caption = 'Billing Manager';
        }
        field(50; "Customer Segment"; Code[20])
        {
            Caption = 'Segment';
            // 2Z: 'Segmento' (Kinto One Modelo 2, Fleet - Renovacao...)
        }

        // ---------------- ASSINATURA (2Z: 78%) ----------------
        field(51; Signed; Boolean)
        {
            Caption = 'Signed';
        }
        field(53; "Master No."; Code[20])
        {
            Caption = 'Master No.';
            TableRelation = "KINTO Master Contract"."Master No.";
            // D4 §49: o contrato por veiculo pendura no instrumento do cliente.
            // Vazio = contrato avulso (compatibilidade com a base anterior).
        }
        field(54; "Master Version No."; Integer)
        {
            Caption = 'Master Version No.';
            // versao dos termos em vigor na assinatura deste contrato
        }
        field(52; "Signature Date"; Date)
        {
            Caption = 'Signature Date';
        }

        field(42; "Vehicle Line Count"; Integer)
        {
            Caption = 'Vehicles';
            // Quantas linhas de veiculo o contrato tem. 0 = ainda no
            // formato antigo 1:1 (veiculo na cabeca, nao migrado).
            FieldClass = FlowField;
            CalcFormula = count("KINTO Contract Vehicle Line" where("Contract No." = field("Contract No.")));
        }
        field(41; "Excess Km Price (above 10%)"; Decimal)
        {
            Caption = 'Excess Km Price (above 10%)';
            DecimalPlaces = 2 : 2;
        }
    }

    keys
    {
        key(PK; "Contract No.") { Clustered = true; }
        key(Idx1; "Customer No.") { }
        key(Idx3; Status) { }
    }
    fieldgroups
    {
        // colunas do dropdown (sem fieldgroup o BC mostra so a chave)
        fieldgroup(DropDown; "Contract No.", "Customer No.", "Customer Name")
        {
        }
    }


    trigger OnInsert()
    var
        CountrySetup: Record "KINTO Country Setup";
        NoSeries: Codeunit "No. Series";
    begin
        "Created By" := UserId;
        "Created DateTime" := CurrentDateTime;
        // Status default do enum (value 0) já é Draft

        if "Contract No." = '' then begin
            if "No. Series" = '' then
                if "No. Series" = '' then
                "No. Series" := CountrySetup.GetDefaultSeries('Contract Series', 'KINTO-CONTR');
            "Contract No." := NoSeries.GetNextNo("No. Series", WorkDate(), true);
        end;
    end;

    trigger OnModify()
    begin
        // Expiração automática fica para o job de varredura de vencimentos (fase futura) —
        // evitar Modify dentro de OnModify (recursão).
    end;


    // ============================================================
    // ACESSORES — leem da LINHA o que antes era campo da cabeca
    // ============================================================
    // Os campos 7,8,9,11-20,25 e 35 foram REMOVIDOS da cabeca na 1.3.4.0.
    // Codigo que precisa do dado usa estes acessores, que leem a linha
    // principal do contrato (o veiculo). Contrato multi-veiculo: o valor
    // devolvido e o do veiculo principal — para dado por veiculo, itere
    // as linhas.
    procedure GetTotalMonthlyFee(): Decimal
    var
        L: Record "KINTO Contract Vehicle Line";
        Soma: Decimal;
    begin
        L.Reset();
        L.SetRange("Contract No.", "Contract No.");
        if L.FindSet() then
            repeat
                Soma += L."Total Monthly Fee";
            until L.Next() = 0;
        exit(Soma);
    end;

    procedure GetStartDate(): Date
    var
        L: Record "KINTO Contract Vehicle Line";
    begin
        if GetPrimaryLine(L) then
            exit(L."Start Date");
        exit(0D);
    end;

    procedure GetOriginalEndDate(): Date
    var
        L: Record "KINTO Contract Vehicle Line";
    begin
        if GetPrimaryLine(L) then
            exit(L."Original End Date");
        exit(0D);
    end;

    procedure GetCurrentEndDate(): Date
    var
        L: Record "KINTO Contract Vehicle Line";
    begin
        if GetPrimaryLine(L) then
            exit(L."Current End Date");
        exit(0D);
    end;

    procedure GetContractTermMonths(): Integer
    var
        L: Record "KINTO Contract Vehicle Line";
    begin
        if GetPrimaryLine(L) then
            exit(L."Contract Term (Months)");
        exit(0);
    end;

    procedure GetMonthlyMileage(): Decimal
    var
        L: Record "KINTO Contract Vehicle Line";
    begin
        if GetPrimaryLine(L) then
            exit(L."Monthly Mileage (km)");
        exit(0);
    end;

    procedure GetMonthlyRent(): Decimal
    var
        L: Record "KINTO Contract Vehicle Line";
    begin
        if GetPrimaryLine(L) then
            exit(L."Monthly Rent");
        exit(0);
    end;

    procedure GetTerminationDate(): Date
    var
        L: Record "KINTO Contract Vehicle Line";
    begin
        if GetPrimaryLine(L) then
            exit(L."Termination Date");
        exit(0D);
    end;

    procedure GetTerminationType(): Enum "KINTO Termination Type"
    var
        L: Record "KINTO Contract Vehicle Line";
    begin
        if GetPrimaryLine(L) then
            exit(L."Termination Type");
        exit(Enum::"KINTO Termination Type"::" ");
    end;

    procedure GetCostCenterCode(): Code[20]
    var
        L: Record "KINTO Contract Vehicle Line";
    begin
        if GetPrimaryLine(L) then
            exit(L."Cost Center Code");
        exit('');
    end;

    procedure GetRetentionIndicated(): Boolean
    var
        L: Record "KINTO Contract Vehicle Line";
    begin
        if GetPrimaryLine(L) then
            exit(L."Retention Fee Indicated");
        exit(false);
    end;

    procedure GetExtensionCount(): Integer
    var
        L: Record "KINTO Contract Vehicle Line";
        Total: Integer;
    begin
        L.Reset();
        L.SetRange("Contract No.", "Contract No.");
        if L.FindSet() then
            repeat
                Total += L."Extension Count";
            until L.Next() = 0;
        exit(Total);
    end;

    procedure GetLicensePlate(): Text[20]
    var
        L: Record "KINTO Contract Vehicle Line";
    begin
        if GetPrimaryLine(L) then
            exit(L."License Plate");
        exit('');
    end;

    procedure GetFixedAssetNo(): Code[20]
    var
        L: Record "KINTO Contract Vehicle Line";
    begin
        if GetPrimaryLine(L) then
            exit(L."Fixed Asset No.");
        exit('');
    end;

    // Escreve na LINHA principal (cria a linha se o contrato ainda nao tiver).
    procedure SetLineTerms(StartDate: Date; TermMonths: Integer; MonthlyMileageKm: Decimal)
    var
        L: Record "KINTO Contract Vehicle Line";
        Mgt: Codeunit "KINTO Contract Vehicle Mgt";
        MonthEnd: Date;
    begin
        if not GetPrimaryLine(L) then begin
            Mgt.EnsureMainLine("Contract No.");
            if not GetPrimaryLine(L) then
                exit;
        end;
        L."Start Date" := StartDate;
        L."Contract Term (Months)" := TermMonths;
        MonthEnd := CalcDate('<CM>', StartDate);
        L."Original End Date" := CalcDate(StrSubstNo('<+%1M>', TermMonths), MonthEnd);
        L."Current End Date" := L."Original End Date";
        L."Monthly Mileage (km)" := MonthlyMileageKm;
        L.Modify(true);
    end;

    procedure Activate()
    var
        Mgt: Codeunit "KINTO Contract Vehicle Mgt";
        ClauseMgt: Codeunit "KINTO Contract Clause Mgt";
        PendingClauses: Integer;
        Line: Record "KINTO Contract Vehicle Line";
        AlreadyActiveErr: Label 'Contract %1 is already active.';
        NoVehiclesErr: Label 'Contract %1 has no vehicle line. Add a vehicle before activating.';
        PendingClausesErr: Label '%1 mandatory clause(s) of contract %2 were not accepted by the customer. Register the acceptance before activating.';
    begin
        TestField("Customer No.");
        if Status = Status::Active then
            Error(AlreadyActiveErr, "Contract No.");

        // D4: clausula obrigatoria do pais precisa estar aceita antes de ativar
        PendingClauses := ClauseMgt.PendingMandatoryClauses("Contract No.");
        if PendingClauses > 0 then
            Error(PendingClausesErr, PendingClauses, "Contract No.");

        Line.Reset();
        Line.SetRange("Contract No.", "Contract No.");
        if Line.IsEmpty() then
            Error(NoVehiclesErr, "Contract No.");

        // A ativacao e POR VEICULO (D4 SP-01.01). A cabeca so acompanha.
        Line.FindSet();
        repeat
            if Line."Line Status" = Line."Line Status"::Draft then
                Mgt.ActivateLine(Line);
        until Line.Next() = 0;

        if Status <> Status::Active then begin
            Status := Status::Active;
            Modify(true);
        end;

        // Ativa as condicoes do contrato
        ContractCondition.Reset();
        ContractCondition.SetRange("Contract No.", "Contract No.");
        if ContractCondition.FindSet() then
            repeat
                ContractCondition.Active := true;
                ContractCondition.Modify(true);
            until ContractCondition.Next() = 0;
    end;

    procedure Terminate(TermType: Enum "KINTO Termination Type"; TermDate: Date)
    var
        Mgt: Codeunit "KINTO Contract Vehicle Mgt";
        Line: Record "KINTO Contract Vehicle Line";
        AlreadyTermErr: Label 'Contract %1 is already terminated.';
    begin
        if Status in [Status::Terminated, Status::Cancelled] then
            Error(AlreadyTermErr, "Contract No.");
        if TermDate = 0D then
            TermDate := WorkDate();

        // O encerramento e POR VEICULO (D5 PP-01). Encerrar na cabeca
        // encerra todas as linhas ativas.
        Line.Reset();
        Line.SetRange("Contract No.", "Contract No.");
        Line.SetFilter("Line Status", '%1|%2', Line."Line Status"::Active, Line."Line Status"::Extended);
        if Line.FindSet() then
            repeat
                Mgt.TerminateLine(Line, TermDate, TermType);
            until Line.Next() = 0;

        Status := Status::Terminated;
        Modify(true);

        ContractCondition.Reset();
        ContractCondition.SetRange("Contract No.", "Contract No.");
        if ContractCondition.FindSet() then
            repeat
                ContractCondition.Active := false;
                ContractCondition."Valid To" := TermDate;
                ContractCondition.Modify(true);
            until ContractCondition.Next() = 0;
    end;

    procedure Extend(NewEndDate: Date; WithRetention: Boolean)
    var
        Mgt: Codeunit "KINTO Contract Vehicle Mgt";
        Line: Record "KINTO Contract Vehicle Line";
        AlreadyTermErr: Label 'Contract %1 is terminated and cannot be extended.';
    begin
        if Status in [Status::Terminated, Status::Cancelled] then
            Error(AlreadyTermErr, "Contract No.");

        // A extensao e PLACA A PLACA (D4 SP-01.01). Este atalho da cabeca
        // estende todas as linhas ativas — util no contrato de 1 veiculo.
        Line.Reset();
        Line.SetRange("Contract No.", "Contract No.");
        Line.SetFilter("Line Status", '%1|%2', Line."Line Status"::Active, Line."Line Status"::Extended);
        if Line.FindSet() then
            repeat
                Mgt.ExtendLine(Line, NewEndDate, WithRetention);
            until Line.Next() = 0;

        Status := Status::Extended;
        Modify(true);

        ContractCondition.Reset();
        ContractCondition.SetRange("Contract No.", "Contract No.");
        if ContractCondition.FindSet() then
            repeat
                ContractCondition.Active := true;
                ContractCondition.Modify(true);
            until ContractCondition.Next() = 0;
    end;

    // "A placa do contrato" — o veiculo principal. Vazio se nao houver linha.
    procedure GetContractVehicleNo(): Code[20]
    var
        Line: Record "KINTO Contract Vehicle Line";
    begin
        if GetPrimaryLine(Line) then
            exit(Line."Vehicle No.");
        exit('');
    end;

    procedure GetPrimaryLine(var Line: Record "KINTO Contract Vehicle Line"): Boolean
    begin
        Line.Reset();
        Line.SetRange("Contract No.", "Contract No.");
        Line.SetFilter("Line Status", '%1|%2', Line."Line Status"::Active, Line."Line Status"::Extended);
        if Line.FindFirst() then
            exit(true);
        Line.Reset();
        Line.SetRange("Contract No.", "Contract No.");
        exit(Line.FindFirst());
    end;

    procedure HasActiveLines(): Boolean
    var
        Line: Record "KINTO Contract Vehicle Line";
    begin
        Line.Reset();
        Line.SetRange("Contract No.", "Contract No.");
        Line.SetFilter("Line Status", '%1|%2', Line."Line Status"::Active, Line."Line Status"::Extended);
        exit(not Line.IsEmpty());
    end;

    var
        VehicleContract: Record "KINTO Vehicle Contract";
        ContractCondition: Record "KINTO Contract Condition";
}