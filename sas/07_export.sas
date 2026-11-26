/* Export aggregate tables only. Never export WORK.CARD or SYNTHETIC_CARDS.
   project_root must be set by the runner. Creates outputs/ if absent. */
%macro export_aggregates;
 %local output_dir;
 %let output_dir=&project_root./outputs;
 options dlcreatedir;
 libname aggout "&output_dir";
 libname aggout clear;
 options nodlcreatedir;
 %export_one(ds=work.quality_summary,name=quality_summary);
 %export_one(ds=work.kpi_treatment,name=kpi_treatment);
 %export_one(ds=work.kpi_sex,name=kpi_sex);
 %export_one(ds=work.kpi_income,name=kpi_income);
 %export_one(ds=work.kpi_havecard,name=kpi_havecard);
 %export_one(ds=work.kpi_education,name=kpi_education);
 %export_one(ds=work.kpi_overall,name=kpi_overall);
 %export_one(ds=work.kpi_survey,name=kpi_survey);
 %export_one(ds=work.synthetic_overall_check,name=synthetic_overall_check);
 %export_one(ds=work.synthetic_hash_check,name=synthetic_treatment_check);
 %export_one(ds=work.synthetic_check_sex,name=synthetic_sex_check);
 %export_one(ds=work.synthetic_check_income,name=synthetic_income_check);
 %export_one(ds=work.synthetic_check_havecard,name=synthetic_havecard_check);
 %export_one(ds=work.synthetic_check_education,name=synthetic_education_check);
 %export_one(ds=work.synthetic_survey_check,name=synthetic_survey_check);
%mend;
%macro export_one(ds=,name=);
 %if not %sysfunc(exist(&ds)) %then %do;
  %put ERROR: Aggregate table &ds missing. Run prerequisite programs.; %abort cancel;
 %end;
 /* Remove display formats so Power BI receives numeric fractions, not percent text. */
 data work.export_aggregate;
  set &ds;
  format _numeric_ best32.;
 run;
 proc export data=work.export_aggregate outfile="&output_dir./&name..csv" dbms=csv replace;
 run;
 %if &syserr>4 %then %do;
  %put ERROR: Aggregate export failed for &name..; %abort cancel;
 %end;
%mend;
proc sql;
 create table work.kpi_overall as
 select count(*) as respondents, sum(chosedom=1) as chose_best,
  mean(chosedom=1) as choice_rate, sum(havecard=1) as card_holders,
  mean(havecard=1) as card_holding_rate from work.card;
quit;
%export_aggregates;

