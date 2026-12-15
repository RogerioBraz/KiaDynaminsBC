page 50338 "KINTO Contract Clause Links"
{
    Caption = 'Contract Clauses';
    PageType = ListPart;
    SourceTable = "KINTO Contract Clause Link";
    ApplicationArea = All;
    Editable = true;
    InsertAllowed = true;
    DeleteAllowed = true;

    // D4 — clausulas aplicadas ao contrato, com snapshot do texto no momento
    // do vinculo. Antes desta pagina a tabela existia sem nenhuma tela:
    // ninguem conseguia registrar quais clausulas o cliente aceitou.

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("Clause Code"; Rec."Clause Code")
                {
                    ApplicationArea = All;
                    TableRelation = "KINTO Contract Clause";
                }
                field("Clause Category"; ClauseCategory)
                {
                    ApplicationArea = All;
                    Editable = false;
                }
                field(Accepted; Rec.Accepted)
                {
                    ApplicationArea = All;
                }
                field("Accepted Date"; Rec."Accepted Date")
                {
                    ApplicationArea = All;
                }
                field("Accepted By"; Rec."Accepted By")
                {
                    ApplicationArea = All;
                }
                field("Clause Text"; Rec."Clause Text")
                {
                    ApplicationArea = All;
                    MultiLine = true;
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(AddMandatory)
            {
                Caption = 'Add Mandatory Clauses';
                ApplicationArea = All;
                Image = Copy;
                ToolTip = 'Insere as clausulas marcadas como obrigatorias para o pais do contrato.';
                trigger OnAction()
                var
                    Mgt: Codeunit "KINTO Contract Clause Mgt";
                begin
                    Mgt.AddMandatoryClauses(Rec."Contract No.");
                    CurrPage.Update(false);
                end;
            }
            action(MarkAccepted)
            {
                Caption = 'Mark Accepted';
                ApplicationArea = All;
                Image = Approve;
                trigger OnAction()
                var
                    Line: Record "KINTO Contract Clause Link";
                begin
                    Line.Reset();
                    Line.SetRange("Contract No.", Rec."Contract No.");
                    Line.SetFilter(Accepted, '=%1', false);
                    if Line.FindSet() then
                        repeat
                            Line.Accepted := true;
                            Line."Accepted Date" := WorkDate();
                            Line."Accepted By" := UserId;
                            Line.Modify(true);
                        until Line.Next() = 0;
                    CurrPage.Update(false);
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    var
        Clause: Record "KINTO Contract Clause";
    begin
        if Clause.Get(Rec."Clause Code") then
            ClauseCategory := Clause."Clause Category";
    end;

    var
        ClauseCategory: Enum "KINTO Clause Category";
}
