codeunit 50360 "KINTO Contract Clause Mgt"
{
    Permissions = tabledata "KINTO Contract Clause Link" = RIMD,
                  tabledata "KINTO Contract Clause" = R;

    // D4 — vinculo das clausulas ao contrato.
    // A tabela 60003 existia desde o inicio sem nenhum codigo que a usasse:
    // o contrato podia ser assinado sem registro de quais clausulas foram
    // aceitas. Estas rotinas fecham esse ciclo.

    /// <summary>
    /// Cria o vinculo das clausulas marcadas como obrigatorias que ainda nao
    /// estao no contrato. O texto e copiado (snapshot) para o vinculo nao
    /// mudar se a clausula mestra for editada depois.
    /// </summary>
    procedure AddMandatoryClauses(ContractNo: Code[20]): Integer
    var
        Contract: Record "KINTO Vehicle Contract";
        Clause: Record "KINTO Contract Clause";
        Link: Record "KINTO Contract Clause Link";
        Added: Integer;
    begin
        if not Contract.Get(ContractNo) then
            exit(0);

        Clause.Reset();
        Clause.SetRange("Is Mandatory", true);
        if Contract."Country Code" <> '' then
            Clause.SetFilter("Country Code", '%1|%2', Contract."Country Code", '');
        Clause.SetRange("Country Code", Contract."Country Code");
        if Clause.IsEmpty() then begin
            Clause.Reset();
            Clause.SetRange("Is Mandatory", true);
        end;

        if Clause.FindSet() then
            repeat
                if not LinkExists(ContractNo, Clause."Clause Code") then begin
                    Link.Init();
                    Link."Contract No." := ContractNo;
                    Link."Clause Code" := Clause."Clause Code";
                    Link."Clause Text" := Clause."Clause Text";
                    Link.Insert(true);
                    Added += 1;
                end;
            until Clause.Next() = 0;

        exit(Added);
    end;

    /// <summary>
    /// Vincula UMA clausula ao contrato. Devolve false se ela ja estava la.
    /// </summary>
    procedure AddClause(ContractNo: Code[20]; ClauseCode: Code[20]): Boolean
    var
        Clause: Record "KINTO Contract Clause";
        Link: Record "KINTO Contract Clause Link";
    begin
        if LinkExists(ContractNo, ClauseCode) then
            exit(false);
        if not Clause.Get(ClauseCode) then
            exit(false);

        Link.Init();
        Link."Contract No." := ContractNo;
        Link."Clause Code" := ClauseCode;
        Link."Clause Text" := Clause."Clause Text";
        Link.Insert(true);
        exit(true);
    end;

    /// <summary>
    /// Registra o aceite do cliente. Sem isso o contrato nao deveria ser
    /// ativado quando existe clausula obrigatoria pendente.
    /// </summary>
    procedure AcceptClause(ContractNo: Code[20]; ClauseCode: Code[20]; AcceptedBy: Text[100])
    var
        Link: Record "KINTO Contract Clause Link";
    begin
        Link.Reset();
        Link.SetRange("Contract No.", ContractNo);
        Link.SetRange("Clause Code", ClauseCode);
        if Link.FindFirst() then begin
            Link.Accepted := true;
            Link."Accepted Date" := WorkDate();
            Link."Accepted By" := CopyStr(AcceptedBy, 1, MaxStrLen(Link."Accepted By"));
            Link.Modify(true);
        end;
    end;

    /// <summary>
    /// Quantas clausulas OBRIGATORIAS do pais ainda nao foram aceitas.
    /// Usado como guarda na ativacao do contrato.
    /// </summary>
    procedure PendingMandatoryClauses(ContractNo: Code[20]): Integer
    var
        Contract: Record "KINTO Vehicle Contract";
        Clause: Record "KINTO Contract Clause";
        Link: Record "KINTO Contract Clause Link";
        Pending: Integer;
    begin
        if not Contract.Get(ContractNo) then
            exit(0);

        Clause.Reset();
        Clause.SetRange("Is Mandatory", true);
        if Contract."Country Code" <> '' then
            Clause.SetFilter("Country Code", '%1|%2', Contract."Country Code", '');
        if Clause.FindSet() then
            repeat
                Link.Reset();
                Link.SetRange("Contract No.", ContractNo);
                Link.SetRange("Clause Code", Clause."Clause Code");
                if Link.FindFirst() then begin
                    if not Link.Accepted then
                        Pending += 1;
                end else
                    Pending += 1;   // nem vinculada esta
            until Clause.Next() = 0;

        exit(Pending);
    end;

    local procedure LinkExists(ContractNo: Code[20]; ClauseCode: Code[20]): Boolean
    var
        Link: Record "KINTO Contract Clause Link";
    begin
        Link.SetRange("Contract No.", ContractNo);
        Link.SetRange("Clause Code", ClauseCode);
        exit(not Link.IsEmpty());
    end;
}
