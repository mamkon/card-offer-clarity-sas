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
