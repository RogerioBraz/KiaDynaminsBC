table 50336 "KINTO Contract Item"
{
    Caption = 'Contract Item';
    DataClassification = CustomerContent;
    LookupPageID = "KINTO Contract Items";

    // ============================================================
    // 3o NIVEL DA ESTRUTURA DO 2Z (evidencia das planilhas reais)
    // ============================================================
    //
    // O export 'Itens de um contrato grande no 2Z' mostra que o veiculo
    // NAO pende do contrato: ele pende de um ITEM, que agrupa por
    // modelo + cor + quantidade.
    //
    //   Contrato -> Aditivo -> CONTRATO ITEM -> Item Veiculo (placa)
    //     16883        0           1                ACQ9B11
    //
    // Colunas reais do item no 2Z: Item, Proposta, Revisao, Cliente
    // Proposta, Item da Proposta, Modelo, Cor, Quantidade,
    // Quantidade Ativo, Quantidade Devolvida, Ativo.
    //
    // Por que importa: um 'contrato grande' tem varios itens (um por
    // modelo/cor) e o preco e negociado por item, nao pelo contrato.
    // Sem esta camada, um contrato com 3 modelos diferentes nao
    // consegue representar que 10 dos 56 veiculos sao Corolla e 46 sao
    // Yaris — que e como o 2Z realmente opera.
    // ============================================================

    fields
    {
        field(1; "Contract No."; Code[20])
        {
            Caption = 'Contract No.';
            TableRelation = "KINTO Vehicle Contract";
            NotBlank = true;
        }
        field(2; "Item No."; Integer)
        {
            Caption = 'Item';
            // numeracao do item DENTRO do contrato (1, 2, 3...), como no 2Z
        }

        // ---------------- ORIGEM (proposta) ----------------
        field(10; "Quote No."; Code[20])
        {
            Caption = 'Proposal No.';
        }
        field(11; "Quote Version"; Integer)
        {
            Caption = 'Proposal Revision';
        }
        field(12; "Quote Item No."; Integer)
        {
            Caption = 'Proposal Item';
        }

        // ---------------- O QUE ESTE ITEM AGRUPA ----------------
        field(20; "Item No. (BC)"; Code[20])
        {
            Caption = 'BC Item No.';
            TableRelation = Item;
        }
        field(21; "Model Description"; Text[100])
        {
            Caption = 'Model';
        }
        field(22; "Color"; Text[50])
        {
            Caption = 'Color';
        }
        field(23; "Segment"; Code[20])
        {
            Caption = 'Segment';
            // Kinto One - Modelo 2, Fleet - Renovacao, etc.
        }

        // ---------------- QUANTIDADES (como no 2Z) ----------------
        field(30; Quantity; Integer)
        {
            Caption = 'Quantity';
            // quantidade contratada neste item
        }
        field(31; "Qty Active"; Integer)
        {
            Caption = 'Qty Active';
            FieldClass = FlowField;
            CalcFormula = count("KINTO Contract Vehicle Line"
                where("Contract No." = field("Contract No."),
                      "Contract Item No." = field("Item No."),
                      "Line Status" = filter(Active|Extended)));
        }
        field(32; "Qty Returned"; Integer)
        {
            Caption = 'Qty Returned';
            FieldClass = FlowField;
            CalcFormula = count("KINTO Contract Vehicle Line"
                where("Contract No." = field("Contract No."),
                      "Contract Item No." = field("Item No."),
                      "Line Status" = filter(Terminated|Expired)));
        }

        // ---------------- VALORES DO ITEM ----------------
        field(40; "Monthly Fee"; Decimal)
        {
            Caption = 'Monthly Fee (per vehicle)';
        }
        field(41; "Item Active"; Boolean)
        {
            Caption = 'Item Active';
            InitValue = true;
        }

        // ---------------- CONTROLE ----------------
        field(50; "Created DateTime"; DateTime)
        {
            Caption = 'Created';
            Editable = false;
        }
        field(51; "Migration Source"; Boolean)
        {
            Caption = 'Created by migration';
            Editable = false;
        }
    }

    keys
    {
        key(PK; "Contract No.", "Item No.") { Clustered = true; }
        key(Idx1; "Quote No.") { }
        key(Idx2; "Item No. (BC)") { }
    }

    trigger OnInsert()
    begin
        if "Created DateTime" = 0DT then
            "Created DateTime" := CurrentDateTime;
        if "Item No." = 0 then
            "Item No." := NextItemNo("Contract No.");
    end;

    // Proximo numero de item livre no contrato
    procedure NextItemNo(ContractNo: Code[20]): Integer
    var
        Item: Record "KINTO Contract Item";
    begin
        Item.Reset();
        Item.SetRange("Contract No.", ContractNo);
        if Item.FindLast() then
            exit(Item."Item No." + 1);
        exit(1);
    end;

    // Quantos veiculos ja foram vinculados a este item
    procedure CountVehicles(ContractNo: Code[20]; ItemNo: Integer): Integer
    var
        Line: Record "KINTO Contract Vehicle Line";
    begin
        Line.Reset();
        Line.SetRange("Contract No.", ContractNo);
        Line.SetRange("Contract Item No.", ItemNo);
        exit(Line.Count());
    end;

    // Soma dos valores mensais dos veiculos do item
    procedure CalcItemMonthlyTotal(ContractNo: Code[20]; ItemNo: Integer): Decimal
    var
        Line: Record "KINTO Contract Vehicle Line";
        Total: Decimal;
    begin
        Line.Reset();
        Line.SetRange("Contract No.", ContractNo);
        Line.SetRange("Contract Item No.", ItemNo);
        Line.SetFilter("Line Status", '%1|%2', Line."Line Status"::Active, Line."Line Status"::Extended);
        if Line.FindSet() then
            repeat
                Total += Line."Total Monthly Fee";
            until Line.Next() = 0;
        exit(Total);
    end;
}
