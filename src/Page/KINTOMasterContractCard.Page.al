page 50340 "KINTO Master Contract Card"
{
    Caption = 'Master Contract';
    PageType = Card;
    SourceTable = "KINTO Master Contract";
    ApplicationArea = All;
    UsageCategory = None;

    // D4 §49 — o instrumento contratual do cliente. Recebe aditivos do
    // contrato por veiculo enquanto esta vigente.

    layout
    {
        area(Content)
        {
            group(General)
            {
                Caption = 'General';
                field("Master No."; Rec."Master No.") { ApplicationArea = All; }
                field("Customer No."; Rec."Customer No.") { ApplicationArea = All; }
                field("Customer Name"; Rec."Customer Name") { ApplicationArea = All; }
                field("Product Segment"; Rec."Product Segment") { ApplicationArea = All; }
                field(Status; Rec.Status) { ApplicationArea = All; }
                field("Country Code"; Rec."Country Code") { ApplicationArea = All; }
                field("Currency Code"; Rec."Currency Code") { ApplicationArea = All; }
            }
            group(Term)
            {
                Caption = 'Term';
                field("Valid From"; Rec."Valid From") { ApplicationArea = All; }
                field("Valid To"; Rec."Valid To") { ApplicationArea = All; }
                field("Current Version No."; Rec."Current Version No.") { ApplicationArea = All; Editable = false; }
                field("Version Reason"; VersionReason)
                {
                    ApplicationArea = All;
                    ToolTip = 'Informe o motivo antes de criar uma nova versao dos termos.';
                }
                field("Contract Count"; Rec."Contract Count") { ApplicationArea = All; }
            }
            group(Signature)
            {
                Caption = 'Signature';
                field(Signed; Rec.Signed) { ApplicationArea = All; }
                field("Signature Date"; Rec."Signature Date") { ApplicationArea = All; }
                field("Signed By"; Rec."Signed By") { ApplicationArea = All; }
                field("Template Code"; Rec."Template Code") { ApplicationArea = All; }
            }
            group(Comments)
            {
                Caption = 'Notes';
                field("Notes"; Rec."Notes") { ApplicationArea = All; MultiLine = true; }
            }
            part(Versions; "KINTO Master Contract Versions")
            {
                ApplicationArea = All;
                SubPageLink = "Master No." = field("Master No.");
            }
            part(Contracts; "KINTO Master Contracts Part")
            {
                ApplicationArea = All;
                SubPageLink = "Master No." = field("Master No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(NewVersion)
            {
                Caption = 'New Version';
                ApplicationArea = All;
                Image = New;
                ToolTip = 'Cria uma versao nova dos termos (taxa KINTO, manutencao, administracao).';
                trigger OnAction()
                begin
                    if VersionReason = '' then begin
                        Message(NeedReasonMsg);
                        exit;
                    end;
                    Rec.CreateVersion(VersionReason);
                    VersionReason := '';
                    CurrPage.Update(false);
                end;
            }
            action(ActivateMaster)
            {
                Caption = 'Activate';
                ApplicationArea = All;
                Image = Approve;
                trigger OnAction()
                begin
                    Rec.Validate(Status, Rec.Status::Active);
                    Rec.Modify(true);
                    CurrPage.Update(false);
                end;
            }
            action(MakeContract)
            {
                Caption = 'New Contract';
                ApplicationArea = All;
                Image = NewDocument;
                trigger OnAction()
                var
                    Contract: Record "KINTO Vehicle Contract";
                begin
                    Contract.Init();
                    Contract."Customer No." := Rec."Customer No.";
                    Contract."Master No." := Rec."Master No.";
                    Contract."Master Version No." := Rec."Current Version No.";
                    Contract."Country Code" := Rec."Country Code";
                    Contract."Currency Code" := Rec."Currency Code";
                    Page.Run(Page::"KINTO Vehicle Contract Card", Contract);
                end;
            }
        }
    }

    var
        NeedReasonMsg: Label 'Informe o motivo da revisão no campo "Version Reason" antes de criar a versão.';
        VersionReason: Text[250];
}
