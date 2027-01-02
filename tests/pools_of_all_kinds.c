// The other half of a session: it calls each kind of `pools_of_all_kinds.wyv` where that was built as one text
#include <stdio.h>
#include <stdlib.h>
int Rounds_trees_(int),Rounds_names_(int),Rounds_texts_(int),Rounds_nested_(int),Rounds_early_(int),Rounds_values_(int),Rounds_mixed_(int);
int main(int c,char**v){int k=atoi(v[1]),n=atoi(v[2]);int(*f[])(int)={Rounds_trees_,Rounds_names_,Rounds_texts_,Rounds_nested_,Rounds_early_,Rounds_values_,Rounds_mixed_};printf("%d\n",f[k](k==6?n/8:n));return 0;}
