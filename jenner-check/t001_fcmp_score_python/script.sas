/* Adapted from final_sas.sas — the repo's PROC FCMP + Python-object pattern
   for scoring an Excel-exported HMEQ dataset from within SAS.
   Edits from the original: the hardcoded Windows paths
   (C:\assets\script.py, C://assets/hmeq_model.sav) are replaced with a
   relative path to the bundled copy of script.py, and work._excelexport
   is populated here with a sample of the repo's own Risk Dataset.xlsx
   rows (the standard HMEQ home-equity dataset) instead of coming from
   the Excel add-in. The FCMP function signature, argument order, and
   scoring DATA step are unchanged from the original file. */

/* Defining FCMP function */
proc fcmp outlib=work.fcmp.pyfuncs;
	/* Defining name and arguments of the Python function to be called */

	function Score_Python(CLAGE, CLNO, DEBTINC, DELINQ, DEROG, LOAN, MORTDUE, NINQ, VALUE, YOJ);
		/* Python object */
		declare object py(python);

		/* Getting Python file */
		rc = py.infile("./script.py");

		/* Send code to Python interpreter */
		rc = py.publish();

		/* Call python function with arguments */
		rc = py.call("score_predictions",CLAGE, CLNO, DEBTINC, DELINQ, DEROG, LOAN, MORTDUE, NINQ, VALUE, YOJ);

		/* Pass Python results to SAS variable */
		MyFCMPResult = py.results["scored"];

		return(MyFCMPResult);
	endsub;
run;

options cmplib=work.fcmp;

/* Sample of the repo's own Risk Dataset.xlsx (the HMEQ home-equity
   dataset) standing in for the Excel add-in export work._excelexport */
data work._excelexport;
	input id bad clage clno debtinc delinq derog loan mortdue ninq value yoj job $ reason $;
	datalines;
101 1 94.366666667 9 34.818261819 0 0 1100 25860 1 39025 10.5 Other HomeImp
201 1 121.83333333 14 34.818261819 2 0 1300 70053 0 68400 7 Other HomeImp
301 1 149.46666667 10 34.818261819 0 0 1500 13500 1 16700 4 Other HomeImp
401 1 173.46666667 20 34.818261819 0 0 1500 65019 1 89235.5 7 Other DebtCon
501 0 93.333333333 14 34.818261819 0 0 1700 97800 0 112000 3 Office HomeImp
601 1 101.46600191 8 37.113613558 0 0 1700 30548 1 40320 9 Other HomeImp
701 1 77.1 17 34.818261819 2 3 1800 48649 1 57037 5 Other HomeImp
801 1 88.766029879 8 36.884894093 0 0 1800 28502 0 43034 11 Other HomeImp
901 1 216.93333333 12 34.818261819 2 0 2000 32700 1 46740 3 Other HomeImp
1001 1 115.8 13 34.818261819 0 0 2000 65019 0 62250 16 Sales HomeImp
;
run;

/* Calling FCMP function from data step */
data work.hmeq_scored;
	set work._excelexport;
	scored_bad = Score_Python(CLAGE, CLNO, DEBTINC, DELINQ, DEROG, LOAN, MORTDUE, NINQ, VALUE, YOJ);
	put scored_bad=;
run;

proc print data=work.hmeq_scored;
run;
