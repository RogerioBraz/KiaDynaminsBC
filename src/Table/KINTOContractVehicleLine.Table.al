table 50330 "KINTO Contract Vehicle Line"
{
    Caption = 'Contract Vehicle Line';
    DataClassification = CustomerContent;
    LookupPageID = "KINTO Contract Vehicle Lines";
    DrillDownPageID = "KINTO Contract Vehicle Lines";

    // ============================================================
    // O "VEHICLE CONTRACT" DA DOCUMENTACAO KINTO (D4/D5)
    //
    // D4 RN-033 / REQ-038: a estrutura e em cascata — master contract,
    // sub-contrato por centro de custo e CONTRATO INDIVIDUAL POR PLACA.
    // D5 (glossario): "Vehicle contract: rental contract for each vehicle
    // (license plate) within the customer contract; it is the unit of
    // termination".
    //
    // Ate 1.2.1.4 o veiculo vivia na CABECA do contrato (1:1), o que
    // impedia: varios veiculos por contrato, extensao placa a placa
    // (D4 SP-01.01), retencao por veiculo (RN-023), encerramento por
    // veiculo (D5 PP-01) e renovacao com mesmo ou novo veiculo (RN-010).
    //
    // Aqui cada linha e UM veiculo dentro do contrato, com a SUA vigencia.
    // As 27 tabelas filhas (Billing Line, Downtime, Claim, Traffic Fine,
    // Maintenance, Return, Settlement...) nao mudam: elas ja carregam
    // "Contract No." + "Vehicle No." desde o inicio.
    // ============================================================

    fields
    {
        field(1; "Contract No."; Code[20])
        {
            Caption = 'Contract No.';
            TableRelation = "KINTO Vehicle Contract";
            NotBlank = true;
        }
        field(2; "Line No."; Integer)
        {
            Caption = 'Line No.';
            AutoIncrement = true;
        }
        field(3; "Vehicle No."; Code[20])
        {
            Caption = 'Vehicle No.';
            TableRelation = "KINTO Inventory Vehicle"."Vehicle No.";
            NotBlank = true;
        }
        field(4; "License Plate"; Text[20])
        {
            Caption = 'License Plate';
            FieldClass = FlowField;
            CalcFormula = lookup("KINTO Inventory Vehicle"."License Plate" where("Vehicle No." = field("Vehicle No.")));
        }
        field(5; "Fixed Asset No."; Code[20])
        {
            Caption = 'Fixed Asset No.';
            TableRelation = "Fixed Asset";
        }
        field(6; "Model Description"; Text[100])
        {
            Caption = 'Model Description';
            // O Inventory Vehicle nao guarda descricao; a referencia e o Item.
            FieldClass = FlowField;
            CalcFormula = lookup(Item.Description where("No." = field("Item No.")));
        }
        field(7; "Item No."; Code[20])
        {
            Caption = 'Item No.';
            FieldClass = FlowField;
            CalcFormula = lookup("KINTO Inventory Vehicle"."Item No." where("Vehicle No." = field("Vehicle No.")));
        }

        // ---------------- VIGENCIA (por placa — D4 SP-01.01) ----------------
        field(10; "Start Date"; Date)
        {
            Caption = 'Start Date';
            NotBlank = true;
        }
        field(11; "Original End Date"; Date)
        {
            Caption = 'Original End Date';
        }
        field(12; "Current End Date"; Date)
        {
            Caption = 'Current End Date';
        }
        field(13; "Contract Term (Months)"; Integer)
        {
            Caption = 'Contract Term (months)';
        }

        // ---------------- STATUS E ENCERRAMENTO (D5) ----------------
        field(20; "Line Status"; Enum "KINTO Contract Status")
        {
            Caption = 'Status';
        }
        field(21; "Termination Date"; Date)
        {
            Caption = 'Termination Date';
        }
        field(22; "Termination Type"; Enum "KINTO Termination Type")
        {
            Caption = 'Termination Type';
        }
        field(23; "Extension Count"; Integer)
        {
            Caption = 'Extension Count';
            Editable = false;
        }
        field(24; "Extended With Penalty"; Boolean)
        {
            Caption = 'Extended With Retention Penalty';
        }
        field(25; "Extension Reason"; Code[20])
        {
            ObsoleteState = Pending;
            ObsoleteReason = 'nunca preenchido: a extensao grava o motivo no aditivo';
            Caption = 'Extension Reason';
            // D4 SP-01.01: motivo da extensao vindo de lista configuravel.
            // Lista simples por enquanto (tabela propria na fase 2).
        }

        // ---------------- VALORES POR VEICULO ----------------
        field(30; "Monthly Rent"; Decimal)
        {
            Caption = 'Monthly Rent';
        }
        field(31; "Total Monthly Fee"; Decimal)
        {
            Caption = 'Total Monthly Fee';
        }
        field(32; "Monthly Mileage (km)"; Decimal)
        {
            Caption = 'Monthly Mileage (km)';
        }
        field(33; "Retention Fee Indicated"; Boolean)
        {
            Caption = 'Retention Fee Indicated';
        }
        field(34; "Cost Center Code"; Code[20])
        {
            Caption = 'Cost Center Code';
        }

        // ---------------- CONTROLE ----------------
        field(40; "Created DateTime"; DateTime)
        {
            Caption = 'Created DateTime';
            Editable = false;
        }
        field(41; "Last Modified DateTime"; DateTime)
        {
            Caption = 'Last Modified';
            Editable = false;
        }
        // ---------------- VINCULO COM O ITEM (3o nivel) ----------------
        field(50; "Contract Item No."; Integer)
        {
            Caption = 'Contract Item';
            // 0 = linha antiga, sem item (migracao 1:1). Itens agrupam
            // por modelo/cor, como no 2Z.
        }

        // ---------------- DADOS OPERACIONAIS DO VEICULO ----------------
        field(51; "Driver Name"; Text[100])
        {
            Caption = 'Driver';
            // 2Z: 'Condutor' — quem esta com o veiculo
        }
        field(52; "Driver Email"; Text[80])
        {
            Caption = 'Driver Email';
        }
        field(53; "Registration UF"; Code[2])
        {
            Caption = 'Registration UF';
            // 2Z: 'UF Emplacamento'
        }
        field(54; Armored; Boolean)
        {
            Caption = 'Armored';
            // entra na matriz de RV (Appendix 3: armor afeta o valor)
        }
        field(55; Tracker; Boolean)
        {
            Caption = 'Tracker';
        }
        field(56; "Branch CNPJ"; Text[20])
        {
            Caption = 'Branch CNPJ';
            // 2Z: 'CNPJ Filial'
        }

        field(43; "Vehicle Provenance"; Enum "KINTO Vehicle Provenance")
        {
            Caption = 'Provenance';
            // 0 km ou REKINTO — define regra de pricing (KIN003 Pricing New and
            // Used Vehicles) e se o PPD padrao se aplica.
        }
        field(44; "Negotiation Type"; Enum "KINTO Negotiation Type")
        {
            Caption = 'Negotiation Type';
            // como este veiculo entrou no contrato (novo, adicionado,
            // renovado, estendido, renegociado)
        }
        field(45; "Previous Contract No."; Code[20])
        {
            ObsoleteState = Pending;
            ObsoleteReason = 'nunca preenchido: a renovacao se identifica pelo Negotiation Type';
            Caption = 'Previous Contract No.';
            // renovacao: aponta o contrato anterior do mesmo veiculo.
            // Explica por que a mesma placa aparece mais de uma vez no 2Z.
        }
        field(42; "Migration Source"; Boolean)
        {
            Caption = 'Created by migration';
            Editable = false;
        }
    }

    keys
    {
        key(PK; "Contract No.", "Line No.") { Clustered = true; }
        key(Vehicle; "Vehicle No.") { }
        key(EndDate; "Current End Date") { }
    }

    trigger OnInsert()
    begin
        if "Created DateTime" = 0DT then
            "Created DateTime" := CurrentDateTime;
        "Last Modified DateTime" := CurrentDateTime;
        if "Contract Term (Months)" < 0 then
            Error('Contract Term (months) cannot be negative: %1', "Contract Term (Months)");
    end;

    trigger OnModify()
    begin
        "Last Modified DateTime" := CurrentDateTime;
    end;

    // ============================================================
    // HELPERS
    // ============================================================

    // Devolve a linha ativa do veiculo, se houver. Usado para impedir
    // que o mesmo veiculo entre em dois contratos ativos (a regra que
    // antes vivia na cabeca).
    procedure FindActiveByVehicle(VehicleNo: Code[20]): Boolean
    begin
        Reset();
        SetRange("Vehicle No.", VehicleNo);
        SetFilter("Line Status", '%1|%2', "Line Status"::Active, "Line Status"::Extended);
        exit(FindFirst());
    end;

    // Quantos veiculos o contrato tem hoje
    procedure CountByContract(ContractNo: Code[20]): Integer
    begin
        Reset();
        SetRange("Contract No.", ContractNo);
        exit(Count());
    end;

    // Vigencia do contrato = menor inicio e maior fim entre as linhas
    procedure CalcContractPeriod(ContractNo: Code[20]; var MinStart: Date; var MaxEnd: Date)
    var
        Line: Record "KINTO Contract Vehicle Line";
    begin
        MinStart := 0D;
        MaxEnd := 0D;
        Line.Reset();
        Line.SetRange("Contract No.", ContractNo);
        if Line.FindSet() then
            repeat
                if (MinStart = 0D) or (Line."Start Date" < MinStart) then
                    MinStart := Line."Start Date";
                if Line."Current End Date" > MaxEnd then
                    MaxEnd := Line."Current End Date";
            until Line.Next() = 0;
    end;

    // Soma dos valores mensais das linhas (a cabeca passa a mostrar total)
    procedure CalcTotalMonthlyFee(ContractNo: Code[20]): Decimal
    var
        Line: Record "KINTO Contract Vehicle Line";
        Total: Decimal;
    begin
        Line.Reset();
        Line.SetRange("Contract No.", ContractNo);
        if Line.FindSet() then
            repeat
                if Line."Line Status" in [Line."Line Status"::Active, Line."Line Status"::Extended] then
                    Total += Line."Total Monthly Fee";
            until Line.Next() = 0;
        exit(Total);
    end;
}
