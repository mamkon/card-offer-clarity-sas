/* Stage 1 only. Regional-bank application is a fictional scenario.
   Requires SAS with XLSX import support. Set project_root to the repository
   directory accessible to SAS. Raw data and WORK tables must not be committed. */
%let project_root=CHANGE_ME;
%let raw_file=&project_root./data/raw/credit_card_project.xlsx;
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
