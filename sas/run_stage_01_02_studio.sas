/* Stage 1 only. Regional-bank application is a fictional scenario.
   Requires SAS with XLSX import support. Set project_root to the repository
   directory accessible to SAS. Raw data and WORK tables must not be committed. */
%let project_root=/home/your_sas_user_id;   /* change before running */
%let raw_file=&project_root./credit card project.xlsx;
options validvarname=v7;

%macro import_quality;
 %if not %sysfunc(fileexist(%superq(raw_file))) %then %do;
  %put ERROR: Workbook missing. Set project_root to the SAS-accessible repository path.;
  %abort cancel;
 %end;

 proc import datafile="&raw_file" out=work.card_source dbms=xlsx replace;
  sheet='cred_card'; getnames=yes;
 run;
 %if &syserr > 4 %then %do;
  %put ERROR: XLSX import failed.;
  %abort cancel;
 %end;

 data work.card;
  set work.card_source;
  age_missing_flag=missing(age);
  age_over100_flag=(not missing(age) and age>100);
  age_quality_flag=max(age_missing_flag,age_over100_flag);
  age_for_stats=age;
  if age_quality_flag then age_for_stats=.;
  label age_quality_flag='Missing age or age greater than 100'
        age_for_stats='Age excluding flagged values for age statistics only';
 run;

 proc sql noprint;
  select count(*) into :source_columns trimmed
  from dictionary.columns where libname='WORK' and memname='CARD_SOURCE';
  create table work.quality_summary as
  select count(*) as row_count,
   &source_columns as source_variables,
   count(distinct resp_id) as unique_resp_id,
   sum(missing(resp_id)) as missing_resp_id,
   count(resp_id)-count(distinct resp_id) as duplicate_resp_id_rows,
   sum(age_missing_flag) as missing_ages,
   sum(age_over100_flag) as ages_over_100,
   sum(age_quality_flag) as flagged_ages,
   count(age_for_stats) as valid_ages_for_statistics,
   sum(chosedom=1) as overall_chosedom_count,
   sum(missing(chosedom)) as missing_chosedom,
   sum(not missing(chosedom) and chosedom not in (0,1)) as invalid_nonmissing_chosedom
  from work.card;
 quit;

 data _null_;
  set work.quality_summary;
  if row_count ne 1603 or source_variables ne 68 or unique_resp_id ne 1603
   or missing_resp_id ne 0 or duplicate_resp_id_rows ne 0
   or missing_ages ne 3 or ages_over_100 ne 1 or flagged_ages ne 4
   or valid_ages_for_statistics ne 1599 or overall_chosedom_count ne 783
   or missing_chosedom ne 0 or invalid_nonmissing_chosedom ne 0 then do;
    put 'ERROR: Stage 1 source checks differ from expected values.';
    abort cancel;
  end;
  put 'NOTE: Stage 1 source checks PASS.';
 run;

 title 'Stage 1 source quality summary';
 proc print data=work.quality_summary noobs; run;
 title 'Age statistics excluding flagged ages; all rows retained';
 proc means data=work.card n nmiss mean std min median max;
  var age_for_stats;
 run;
 title;
%mend;
%import_quality;


/* Run 01_import_quality.sas first, in the same SAS session.
   Regional-bank application is fictional. Retain every respondent. */
%macro choice_rate(by=, out=);
 proc sql;
  create table &out as
  select &by,
   count(*) as respondents,
   sum(chosedom=1) as chose_best,
   calculated chose_best / calculated respondents as choice_rate format=percent8.1
  from work.card
  group by &by
  order by &by;
 quit;
%mend choice_rate;

%choice_rate(by=%str(video, tagline), out=work.kpi_treatment);
%choice_rate(by=male, out=work.kpi_sex);
%choice_rate(by=hh_inc, out=work.kpi_income);
%choice_rate(by=havecard, out=work.kpi_havecard);
%choice_rate(by=highest_ed, out=work.kpi_education);

title 'Correct choice by video and tagline';
proc print data=work.kpi_treatment noobs; run;
title 'Correct choice by sex: male=0 female, male=1 male';
proc print data=work.kpi_sex noobs; run;
title 'Correct choice by household income';
proc print data=work.kpi_income noobs; run;
title 'Correct choice by card holding';
proc print data=work.kpi_havecard noobs; run;
title 'Correct choice by education';
proc print data=work.kpi_education noobs; run;
title;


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


/* Run 01-03 first. Regional-bank application is fictional.
   Pearson Chi-Square is the comparison statistic, not continuity-adjusted chi-square.
   PROC FREQ and LOGISTIC exclude missing model fields by default. */
title 'Pearson chi-square: video and correct choice';
proc freq data=work.card;
 tables video*chosedom / chisq;
run;
title 'Pearson chi-square: tagline and correct choice';
proc freq data=work.card;
 tables tagline*chosedom / chisq;
run;
title 'Pearson chi-square: income and correct choice';
proc freq data=work.card;
 tables hh_inc*chosedom / chisq;
run;
title 'Correct-choice logistic model with interaction';
proc logistic data=work.card;
 class video(ref='Baseline') tagline(ref='No taglines') / param=ref;
 model chosedom(event="1") = video tagline video*tagline;
run;
title;

/* Card holding is not randomized: report association, never causation. */
title 'Association only: card holding and correct choice';
proc freq data=work.card;
 tables havecard*chosedom / chisq;
run;
title;

