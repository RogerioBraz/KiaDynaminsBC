codeunit 50361 "KINTO Test Suite"
{
    // Testes de regra de negocio do ciclo do contrato.
    //
    // DESENHO: nenhum teste lanca erro. Cada um devolve Text ('' = passou)
    // e as verificacoes sao comparacoes diretas.
    //
    // Por que: AL nao tem try/catch. Se um teste lancasse erro, ele
    // escaparia de RunAll e da pagina — e a pagina nao abriria. O proprio
    // sintoma que o Rogerio viu ("nada acontece") seria identico.
    // Para os casos negativos (extensao retroativa, clausula pendente) o
    // teste verifica a PREDICAO usada pela rotina, nao o erro dela.

    Subtype = Test;

    var
        Failures: Text;

    trigger OnRun()
    begin
        RunAll();
    end;

    procedure RunAll(): Text
    begin
        Failures := '';
        AddResult('ActivateWithTwoVehicles', TestActivateWithTwoVehicles());
        AddResult('TerminateOneKeepsOther', TestTerminateOneKeepsOther());
        AddResult('ExtendRejectsEarlierDate', TestExtendRejectsEarlierDate());
        AddResult('ActivationBlockedByPendingClause', TestActivationBlockedByPendingClause());
        AddResult('MasterVersionChain', TestMasterVersionChain());
        exit(Failures);
    end;

    local procedure AddResult(TestName: Text; ErrorTxt: Text)
    begin
        if ErrorTxt <> '' then
            Failures += TestName + ': ' + CopyStr(ErrorTxt, 1, 220) + ' || ';
    end;

    local procedure Check(Ok: Boolean; Msg: Text): Text
    begin
        if Ok then
            exit('');
        exit(Msg);
    end;

    // ---------------------------------------------------------------
    // 1. contrato com 2 veiculos ativa os dois
    // ---------------------------------------------------------------
    procedure TestActivateWithTwoVehicles(): Text
    var
        Contract: Record "KINTO Vehicle Contract";
        Line: Record "KINTO Contract Vehicle Line";
        ContractNo: Code[20];
        Err: Text;
    begin
        ContractNo := CreateContractWithVehicles(2, true);
        if ContractNo = '' then
            exit('nao consegui criar o contrato de teste');

        Contract.Get(ContractNo);
        Contract.Activate();

        Line.Reset();
        Line.SetRange("Contract No.", ContractNo);
        Line.SetRange("Line Status", Line."Line Status"::Active);
        Err := Check(Line.Count() = 2,
            StrSubstNo('esperava 2 linhas ativas, achei %1', Line.Count()));

        Contract.Get(ContractNo);
        if Err = '' then
            Err := Check(Contract.Status = Contract.Status::Active, 'cabeca nao ficou Active');

        Cleanup(ContractNo);
        exit(Err);
    end;

    // ---------------------------------------------------------------
    // 2. encerrar UM veiculo mantem os outros ativos (D5 PP-01)
    // ---------------------------------------------------------------
    procedure TestTerminateOneKeepsOther(): Text
    var
        Contract: Record "KINTO Vehicle Contract";
        Line: Record "KINTO Contract Vehicle Line";
        Mgt: Codeunit "KINTO Contract Vehicle Mgt";
        ContractNo: Code[20];
        Err: Text;
    begin
        ContractNo := CreateContractWithVehicles(2, true);
        if ContractNo = '' then
            exit('nao consegui criar o contrato de teste');

        Contract.Get(ContractNo);
        Contract.Activate();

        Line.Reset();
        Line.SetRange("Contract No.", ContractNo);
        Line.SetRange("Line Status", Line."Line Status"::Active);
        if not Line.FindFirst() then
            exit('nenhuma linha ativa para encerrar');

        Mgt.TerminateLine(Line, WorkDate(), Line."Termination Type"::"Early Cancellation");

        Line.Reset();
        Line.SetRange("Contract No.", ContractNo);
        Line.SetRange("Line Status", Line."Line Status"::Active);
        Err := Check(Line.Count() = 1,
            StrSubstNo('esperava 1 veiculo ativo restante, achei %1', Line.Count()));

        if Err = '' then begin
            Contract.Get(ContractNo);
            Err := Check(Contract.Status <> Contract.Status::Terminated,
                'contrato encerrou mesmo com veiculo ativo');
        end;

        Cleanup(ContractNo);
        exit(Err);
    end;

    // ---------------------------------------------------------------
    // 3. extensao para data anterior e invalida (D4 SP-01.01)
    // ---------------------------------------------------------------
    procedure TestExtendRejectsEarlierDate(): Text
    var
        Contract: Record "KINTO Vehicle Contract";
        Line: Record "KINTO Contract Vehicle Line";
        Mgt: Codeunit "KINTO Contract Vehicle Mgt";
        ContractNo: Code[20];
        Err: Text;
        DataAntiga: Date;
    begin
        ContractNo := CreateContractWithVehicles(1, true);
        if ContractNo = '' then
            exit('nao consegui criar o contrato de teste');

        Contract.Get(ContractNo);
        Contract.Activate();

        Line.Reset();
        Line.SetRange("Contract No.", ContractNo);
        if not Line.FindFirst() then
            exit('contrato sem linha');

        DataAntiga := CalcDate('<-1M>', Line."Current End Date");

        // verifica a predicao que a rotina usa — sem disparar o erro
        Err := Check(not Mgt.IsExtensionDateValid(Line, DataAntiga),
            'aceitaria data anterior ao fim atual');

        if Err = '' then begin
            // e confirma que a data valida passa
            Err := Check(Mgt.IsExtensionDateValid(Line, CalcDate('<+1M>', Line."Current End Date")),
                'recusaria uma data valida');
        end;

        Cleanup(ContractNo);
        exit(Err);
    end;

    // ---------------------------------------------------------------
    // 4. clausula obrigatoria pendente e contabilizada
    // ---------------------------------------------------------------
    procedure TestActivationBlockedByPendingClause(): Text
    var
        Contract: Record "KINTO Vehicle Contract";
        Clause: Record "KINTO Contract Clause";
        ClauseMgt: Codeunit "KINTO Contract Clause Mgt";
        Link: Record "KINTO Contract Clause Link";
        ContractNo: Code[20];
        Pendentes: Integer;
        Err: Text;
    begin
        Clause.Reset();
        Clause.SetRange("Is Mandatory", true);
        if Clause.IsEmpty() then
            exit('');   // ambiente sem clausula obrigatoria: nao se aplica

        // CUIDADO: Seed.CreateActiveContract JA ATIVA o contrato e, para isso,
        // vincula e aceita as obrigatorias (senao nenhum demo ativaria). Um
        // contrato vindo do seed NUNCA tem pendencia — foi por isso que este
        // teste falhava na 1.5.3.0 sem a guarda estar quebrada.
        //
        // O cenario real de pendencia: clausula obrigatoria que EXISTE depois
        // da vinculacao. Aqui: cria o contrato (ja aceito), adiciona uma
        // obrigatoria nova ao catalogo e verifica que ela passa a contar.
        ContractNo := CreateContractWithVehicles(1, true);
        if ContractNo = '' then
            exit('nao consegui criar o contrato de teste');

        Err := Check(ClauseMgt.PendingMandatoryClauses(ContractNo) = 0,
            'contrato recem-aceito ja nasce com pendencia');

        if Err = '' then begin
            // idempotencia: uma execucao anterior que falhou pode ter deixado
            // a clausula de teste no catalogo
            if Clause.Get('TST-MAND') then begin
                Link.Reset();
                Link.SetRange("Clause Code", 'TST-MAND');
                if not Link.IsEmpty() then
                    Link.DeleteAll();
                Clause.Delete(true);
            end;

            // nova obrigatoria GLOBAL (sem pais) — o caso que o SetRange
            // sobrescrevendo o SetFilter escondia
            Clause.Init();
            Clause."Clause Code" := 'TST-MAND';
            Clause.Description := 'Clausula obrigatoria de teste';
            Clause."Clause Category" := Clause."Clause Category"::Legal;
            Clause."Clause Text" := 'Clausula criada pela suite de testes.';
            Clause."Country Code" := '';
            Clause."Is Mandatory" := true;
            Clause.Active := true;
            if not Clause.Insert(true) then
                exit('nao consegui criar a clausula de teste');

            Pendentes := ClauseMgt.PendingMandatoryClauses(ContractNo);
            Err := Check(Pendentes > 0,
                'obrigatoria global nao foi contabilizada como pendente');
        end;

        if Err = '' then begin
            // e o aceite precisa zerar
            AcceptAllClauses(ContractNo);
            Pendentes := ClauseMgt.PendingMandatoryClauses(ContractNo);
            Err := Check(Pendentes = 0,
                StrSubstNo('ainda ve %1 pendente(s) depois do aceite', Pendentes));
        end;

        // limpa a clausula de teste (ela nao pode ficar no catalogo)
        if Clause.Get('TST-MAND') then begin
            Link.Reset();
            Link.SetRange("Clause Code", 'TST-MAND');
            if not Link.IsEmpty() then
                Link.DeleteAll();
            Clause.Delete(true);
        end;

        Cleanup(ContractNo);
        exit(Err);
    end;

    // ---------------------------------------------------------------
    // 5. master contract -> versao -> contrato (KIN003)
    // ---------------------------------------------------------------
    procedure TestMasterVersionChain(): Text
    var
        Master: Record "KINTO Master Contract";
        Version: Record "KINTO Master Contract Version";
        Contract: Record "KINTO Vehicle Contract";
        Cust: Record Customer;
        Err: Text;
    begin
        Cust.Reset();
        if not Cust.FindFirst() then
            exit('');   // sem cliente no ambiente: nao se aplica

        Master.Init();
        Master."Customer No." := Cust."No.";
        Master."Country Code" := 'BR';
        Master.Insert(true);

        Err := Check(Master."Master No." <> '', 'master criado sem numero');
        if Err <> '' then
            exit(Err);

        Master.CreateVersion('Termos iniciais');
        Err := Check(Master."Current Version No." = 1, 'primeira versao deveria ser 1');

        if Err = '' then begin
            Master.CreateVersion('Mudanca da taxa KINTO');
            Err := Check(Master."Current Version No." = 2, 'segunda versao deveria ser 2');
        end;

        if Err = '' then begin
            Version.Reset();
            Version.SetRange("Master No.", Master."Master No.");
            Err := Check(Version.Count() = 2,
                StrSubstNo('esperava 2 versoes, achei %1', Version.Count()));
        end;

        if Err = '' then begin
            Contract.Init();
            Contract."Customer No." := Cust."No.";
            Contract."Master No." := Master."Master No.";
            Contract."Master Version No." := Master."Current Version No.";
            Contract.Insert(true);
            Err := Check(Contract."Master Version No." = 2, 'contrato nao fixou a versao 2');
            Contract.Delete(true);
        end;

        Version.Reset();
        Version.SetRange("Master No.", Master."Master No.");
        if not Version.IsEmpty() then
            Version.DeleteAll();
        Master.Delete(true);
        exit(Err);
    end;

    // ===============================================================
    // APOIO
    // ===============================================================

    local procedure CreateContractWithVehicles(VehicleCount: Integer; AcceptClauses: Boolean): Code[20]
    var
        Seed: Codeunit "KINTO Demo Data Seed";
        Contract: Record "KINTO Vehicle Contract";
        Line: Record "KINTO Contract Vehicle Line";
        Vehicle: Record "KINTO Inventory Vehicle";
        ContractNo: Code[20];
        NextLineNo: Integer;
        I: Integer;
    begin
        ContractNo := Seed.CreateActiveContract('BR', 24, 1500, 3.4);
        Contract.Get(ContractNo);

        // O seed ja cria 1 veiculo + 1 linha (Line No. 10000). Para os
        // testes que precisam de N veiculos, crio veiculos PROPRIOS aqui em
        // vez de pescar "Available" do ambiente: em 16/12 o loop pegou um
        // veiculo com "Vehicle No." vazio e a linha 20000 nasceu sem placa.
        NextLineNo := 20000;
        I := 1;
        while CountLines(ContractNo) < VehicleCount do begin
            if I > 20 then
                break;   // nao entra em loop infinito se algo recusar o insert

            Vehicle.Init();
            Vehicle."Vehicle No." := StrSubstNo('TST-%1', NextLineNo);
            Vehicle."License Plate" := StrSubstNo('TST%1A99', NextLineNo);
            Vehicle."Vehicle Condition" := Vehicle."Vehicle Condition"::Used;
            Vehicle."Current Odometer" := 10000;
            Vehicle."Acquisition Date" := CalcDate('<-12M>', WorkDate());
            Vehicle."Country Code" := 'BR';
            if not Vehicle.Insert(true) then begin
                I += 1;
                NextLineNo += 10000;
                continue;
            end;

            Line.Init();
            Line."Contract No." := ContractNo;
            Line."Line No." := NextLineNo;
            Line."Vehicle No." := Vehicle."Vehicle No.";
            Line."Start Date" := CalcDate('<-2M>', WorkDate());
            Line."Contract Term (Months)" := 24;
            Line."Current End Date" := CalcDate('<+22M>', WorkDate());
            Line."Line Status" := Line."Line Status"::Draft;
            Line.Insert(true);

            I += 1;
            NextLineNo += 10000;
        end;

        // Uma linha SEM veiculo quebraria ActivateLine com "Vehicle No. must
        // have a value". O seed deixa a 10000 assim quando a No. Series do
        // veiculo nao gerou numero. Aqui ela e preenchida com um dos veiculos
        // deste contrato; se nao houver nenhum, sai.
        Line.Reset();
        Line.SetRange("Contract No.", ContractNo);
        Line.SetRange("Vehicle No.", '');
        if Line.FindSet() then
            repeat
                Vehicle.Reset();
                Vehicle.SetFilter("Vehicle No.", 'TST-*');
                if Vehicle.FindFirst() then begin
                    Line."Vehicle No." := Vehicle."Vehicle No.";
                    Line.Modify(true);
                end else
                    Line.Delete(true);
            until Line.Next() = 0;

        // deixa tudo em Draft para o teste controlar a ativacao
        Line.Reset();
        Line.SetRange("Contract No.", ContractNo);
        if Line.FindSet() then
            repeat
                if Line."Line Status" <> Line."Line Status"::Draft then begin
                    Line."Line Status" := Line."Line Status"::Draft;
                    Line.Modify(true);
                end;
            until Line.Next() = 0;

        Contract.Get(ContractNo);
        if Contract.Status = Contract.Status::Active then begin
            Contract.Status := Contract.Status::Draft;
            Contract.Modify(true);
        end;

        if AcceptClauses then
            AcceptAllClauses(ContractNo);
        exit(ContractNo);
    end;

    local procedure CountLines(ContractNo: Code[20]): Integer
    var
        Line: Record "KINTO Contract Vehicle Line";
    begin
        Line.Reset();
        Line.SetRange("Contract No.", ContractNo);
        exit(Line.Count());
    end;

    local procedure AcceptAllClauses(ContractNo: Code[20])
    var
        ClauseMgt: Codeunit "KINTO Contract Clause Mgt";
        Link: Record "KINTO Contract Clause Link";
    begin
        ClauseMgt.AddMandatoryClauses(ContractNo);
        Link.Reset();
        Link.SetRange("Contract No.", ContractNo);
        if Link.FindSet() then
            repeat
                Link.Accepted := true;
                Link."Accepted Date" := WorkDate();
                Link."Accepted By" := 'TEST';
                Link.Modify(true);
            until Link.Next() = 0;
    end;

    local procedure Cleanup(ContractNo: Code[20])
    var
        Contract: Record "KINTO Vehicle Contract";
        Line: Record "KINTO Contract Vehicle Line";
        Link: Record "KINTO Contract Clause Link";
        Vehicle: Record "KINTO Inventory Vehicle";
        Ledger: Record "KINTO Fleet Movement Ledger";
    begin
        if not Contract.Get(ContractNo) then
            exit;
        Link.Reset();
        Link.SetRange("Contract No.", ContractNo);
        if not Link.IsEmpty() then
            Link.DeleteAll();
        Line.Reset();
        Line.SetRange("Contract No.", ContractNo);
        if not Line.IsEmpty() then
            Line.DeleteAll();
        Contract.Delete(true);

        // veiculos criados por este teste (prefixo TST) saem junto, senao
        // cada execucao deixa lixo no ambiente. O ledger de movimento primeiro:
        // ele referencia o veiculo e ficaria orfao.
        Ledger.Reset();
        Ledger.SetFilter("Vehicle No.", 'TST-*');
        if not Ledger.IsEmpty() then
            Ledger.DeleteAll();

        Vehicle.Reset();
        Vehicle.SetFilter("Vehicle No.", 'TST-*');
        if not Vehicle.IsEmpty() then
            Vehicle.DeleteAll();
    end;
}
