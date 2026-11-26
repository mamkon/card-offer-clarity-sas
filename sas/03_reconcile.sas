/* Run 01 and 02 first. Compare exact counts, never rounded rates. */
%macro reconcile_all;
 %local source_n source_best;
 proc sql noprint;
  select count(*), sum(chosedom=1)
   into :source_n trimmed, :source_best trimmed
  from work.card;
 quit;
 data _null_;
  if &source_n ne 1603 or &source_best ne 783 then do;
   put 'ERROR: Source totals differ from 783 best choices among 1603 respondents.';
   abort cancel;
  end;
 run;
 %reconcile_one(ds=work.kpi_treatment);
 %reconcile_one(ds=work.kpi_sex);
 %reconcile_one(ds=work.kpi_income);
 %reconcile_one(ds=work.kpi_havecard);
 %reconcile_one(ds=work.kpi_education);
 data _null_;
  put 'NOTE: Reconciled. 783 of 1603 respondents chose the best card.';
 run;
%mend reconcile_all;

%macro reconcile_one(ds=);
 %local kpi_n kpi_best;
 %if not %sysfunc(exist(&ds)) %then %do;
  %put ERROR: Required KPI table &ds does not exist.;
  %abort cancel;
 %end;
 proc sql noprint;
  select sum(respondents), sum(chose_best)
   into :kpi_n trimmed, :kpi_best trimmed
  from &ds;
 quit;
 data _null_;
  if &kpi_n ne &source_n or &kpi_best ne &source_best then do;
   put "ERROR: KPI totals do not reconcile for &ds..";
   abort cancel;
  end;
 run;
%mend reconcile_one;

%reconcile_all;
