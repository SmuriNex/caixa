import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const navy = Color(0xFF123B59), blue = Color(0xFF087B9B), green = Color(0xFF13845E), red = Color(0xFFC94852);
const entries = {'dinheiro':'Dinheiro','pix':'Pix','credito':'Crédito','debito':'Débito','boleto':'Boleto','investimento':'Investimento','outro':'Outro'};
const exits = {'salario':'Salário','despesas':'Despesas','contas':'Contas','investimentos':'Investimentos','marketing':'Marketing','outros':'Outros'};
const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
bool get cloudReady => supabaseUrl.startsWith('https://') && supabaseKey.isNotEmpty;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Intl.defaultLocale = 'pt_BR';
  if (cloudReady) await Supabase.initialize(url: supabaseUrl, publishableKey: supabaseKey, authOptions: const FlutterAuthClientOptions(autoRefreshToken: true));
  runApp(const NilLavApp());
}

class NilLavApp extends StatelessWidget {
  const NilLavApp({super.key});
  @override Widget build(BuildContext context) => MaterialApp(debugShowCheckedModeBanner:false,title:'NIL LAV Caixa',theme:ThemeData(useMaterial3:true,colorScheme:ColorScheme.fromSeed(seedColor:blue),scaffoldBackgroundColor:const Color(0xFFF2F7F9),inputDecorationTheme:const InputDecorationTheme(border:OutlineInputBorder())),home:cloudReady?const SessionGate():const CloudSetupPage());
}

class CloudSetupPage extends StatelessWidget { const CloudSetupPage({super.key}); @override Widget build(BuildContext c)=>Scaffold(body:Center(child:Card(child:Padding(padding:const EdgeInsets.all(28),child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:460),child:const Column(mainAxisSize:MainAxisSize.min,children:[Icon(Icons.cloud_off,size:48,color:blue),SizedBox(height:16),Text('NIL LAV Caixa',style:TextStyle(fontSize:27,fontWeight:FontWeight.bold,color:navy)),SizedBox(height:10),Text('A versão em nuvem ainda não está configurada neste ambiente.',textAlign:TextAlign.center),SizedBox(height:10),Text('Informe somente SUPABASE_URL e SUPABASE_PUBLISHABLE_KEY ao gerar o aplicativo. A chave secreta nunca entra no app.',textAlign:TextAlign.center)])))))); }

class SessionGate extends StatefulWidget { const SessionGate({super.key}); @override State<SessionGate> createState()=>_SessionGateState(); }
class _SessionGateState extends State<SessionGate> { Session? session; StreamSubscription<AuthState>? sub;
  @override void initState(){super.initState();_restore();sub=Supabase.instance.client.auth.onAuthStateChange.listen((event){if(mounted)setState(()=>session=event.session);});}
  Future<void> _restore() async {final prefs=await SharedPreferences.getInstance(); final keepSignedIn=prefs.getBool('keep_signed_in')??true; if(!keepSignedIn && Supabase.instance.client.auth.currentSession!=null) await Supabase.instance.client.auth.signOut(); if(mounted)setState(()=>session=Supabase.instance.client.auth.currentSession);}
  @override void dispose(){sub?.cancel();super.dispose();} @override Widget build(BuildContext c)=>session==null?const LoginPage():const Shell(); }

class LoginPage extends StatefulWidget { const LoginPage({super.key}); @override State<LoginPage> createState()=>_LoginPageState(); }
class _LoginPageState extends State<LoginPage>{final email=TextEditingController(),password=TextEditingController();bool keep=true,loading=false;
  void note(String v)=>ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(v)));
  Future<void> login() async {if(email.text.trim().isEmpty||password.text.isEmpty){note('Informe e-mail e senha.');return;}setState(()=>loading=true);try{await Supabase.instance.client.auth.signInWithPassword(email:email.text.trim(),password:password.text);final p=await SharedPreferences.getInstance();await p.setBool('keep_signed_in',keep);if(!keep)await Supabase.instance.client.auth.signOut();}on AuthException catch(e){note(e.message);}catch(_){note('Não foi possível entrar.');}if(mounted)setState(()=>loading=false);}
  @override void dispose(){email.dispose();password.dispose();super.dispose();}
  @override Widget build(BuildContext c)=>Scaffold(body:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:430),child:Card(child:Padding(padding:const EdgeInsets.all(28),child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[const Text('NIL LAV',style:TextStyle(fontSize:30,fontWeight:FontWeight.bold,color:navy)),const SizedBox(height:6),const Text('Entre para acessar o caixa.'),const SizedBox(height:22),TextField(controller:email,keyboardType:TextInputType.emailAddress,decoration:const InputDecoration(labelText:'E-mail')),const SizedBox(height:14),TextField(controller:password,obscureText:true,onSubmitted:(_)=>login(),decoration:const InputDecoration(labelText:'Senha')),CheckboxListTile(contentPadding:EdgeInsets.zero,value:keep,onChanged:(v)=>setState(()=>keep=v??true),title:const Text('Manter conectado')),FilledButton(onPressed:loading?null:login,child:Text(loading?'Entrando...':'ENTRAR'))]))))));}

class Move { const Move(this.id,this.date,this.kind,this.category,this.description,this.amount,this.reference);final String id,kind,category,description;final DateTime date;final Decimal amount;final String? reference;factory Move.from(Map<String,dynamic> j)=>Move(j['id'].toString(),DateTime.parse(j['movement_date']),j['kind'],j['category'],j['description'],Decimal.parse(j['amount'].toString()),j['reference']);}
class Totals { const Totals(this.entry,this.exit);final Decimal entry,exit;Decimal get result=>entry-exit;}
String dateSql(DateTime d)=>DateFormat('yyyy-MM-dd').format(d);String money(Decimal d)=>NumberFormat.currency(locale:'pt_BR',symbol:'R\$').format(d.toDouble());DateTime monday(DateTime d)=>DateTime(d.year,d.month,d.day).subtract(Duration(days:d.weekday-1));

class CashApi { final client=Supabase.instance.client;
  Future<List<Move>> list(DateTime start,DateTime end)=>client.from('movements').select().gte('movement_date',dateSql(start)).lte('movement_date',dateSql(end)).order('movement_date',ascending:false).order('created_at',ascending:false).range(0,49).then((v)=>(v as List).cast<Map<String,dynamic>>().map(Move.from).toList());
  Future<Totals> total(DateTime start,DateTime end)=>client.rpc('cash_book_summary',params:{'period_start':dateSql(start),'period_end':dateSql(end)}).then((v){final row=(v as List).isEmpty?<String,dynamic>{}:(v.first as Map<String,dynamic>);return Totals(Decimal.parse((row['entries']??0).toString()),Decimal.parse((row['exits']??0).toString()));});
  Future<void> save({required DateTime date,required String kind,required String category,required String description,required Decimal amount,String? reference})=>client.from('movements').insert({'movement_date':dateSql(date),'kind':kind,'category':category,'description':description.trim(),'reference':reference?.trim().isEmpty??true?null:reference!.trim(),'amount':amount.toString(),'created_by':client.auth.currentUser!.id});
}

class Shell extends StatefulWidget { const Shell({super.key}); @override State<Shell> createState()=>_ShellState(); }
class _ShellState extends State<Shell>{int tab=0;final api=CashApi();@override Widget build(BuildContext c){final pages=[Summary(api),NewMove(api),History(api)];return Scaffold(appBar:AppBar(title:const Text('NIL LAV DEV · Ambiente de teste'),backgroundColor:navy,foregroundColor:Colors.white,actions:[IconButton(tooltip:'Sair',onPressed:()=>Supabase.instance.client.auth.signOut(),icon:const Icon(Icons.logout))]),body:SafeArea(child:pages[tab]),bottomNavigationBar:NavigationBar(selectedIndex:tab,onDestinationSelected:(v)=>setState(()=>tab=v),destinations:const[NavigationDestination(icon:Icon(Icons.home_outlined),selectedIcon:Icon(Icons.home),label:'Resumo'),NavigationDestination(icon:Icon(Icons.add_circle_outline),selectedIcon:Icon(Icons.add_circle),label:'Novo lançamento'),NavigationDestination(icon:Icon(Icons.history),label:'Histórico')]));}}

class Summary extends StatelessWidget { const Summary(this.api,{super.key});final CashApi api;@override Widget build(BuildContext c){final start=monday(DateTime.now()),end=monday(DateTime.now()).add(const Duration(days:6));return TotalView(api:api,start:start,end:end,title:'Semana atual');}}
class TotalView extends StatelessWidget { const TotalView({super.key,required this.api,required this.start,required this.end,required this.title});final CashApi api;final DateTime start,end;final String title;@override Widget build(BuildContext c)=>FutureBuilder<Totals>(future:api.total(start,end),builder:(c,s){if(!s.hasData)return const Center(child:CircularProgressIndicator());final t=s.data!;return ListView(padding:const EdgeInsets.all(18),children:[Text(title,style:Theme.of(c).textTheme.headlineSmall),Text('${DateFormat('dd/MM/yyyy').format(start)} até ${DateFormat('dd/MM/yyyy').format(end)}'),const SizedBox(height:16),TotalCard('Entradas',t.entry,green),TotalCard('Saídas',t.exit,red),TotalCard('Resultado',t.result,t.result<Decimal.zero?red:green)]);});}
class TotalCard extends StatelessWidget { const TotalCard(this.name,this.value,this.color,{super.key});final String name;final Decimal value;final Color color;@override Widget build(BuildContext c)=>Card(child:Padding(padding:const EdgeInsets.all(20),child:Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[Text(name),Text(money(value),style:TextStyle(color:color,fontSize:22,fontWeight:FontWeight.bold))])));}

class NewMove extends StatefulWidget { const NewMove(this.api,{super.key});final CashApi api;@override State<NewMove> createState()=>_NewMoveState(); }
class _NewMoveState extends State<NewMove>{String kind='entrada',category='dinheiro';DateTime date=DateTime.now();final description=TextEditingController(),amount=TextEditingController(),reference=TextEditingController();bool saving=false;Map<String,String>get cats=>kind=='entrada'?entries:exits;void note(String s)=>ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(s)));Future<void> save()async{final value=Decimal.tryParse(amount.text.replaceAll('.','').replaceAll(',','.'));if(value==null||value<=Decimal.zero||description.text.trim().isEmpty){note('Informe descrição e valor válido.');return;}setState(()=>saving=true);try{await widget.api.save(date:date,kind:kind,category:category,description:description.text,amount:value,reference:reference.text);description.clear();amount.clear();reference.clear();note('Lançamento salvo.');}catch(_){note('Não foi possível salvar.');}if(mounted)setState(()=>saving=false);}@override void dispose(){description.dispose();amount.dispose();reference.dispose();super.dispose();}@override Widget build(BuildContext c)=>ListView(padding:const EdgeInsets.all(18),children:[Text('Novo lançamento',style:Theme.of(c).textTheme.headlineSmall),const SizedBox(height:16),SegmentedButton<String>(segments:const[ButtonSegment(value:'entrada',label:Text('Entrada')),ButtonSegment(value:'saida',label:Text('Saída'))],selected:{kind},onSelectionChanged:(v)=>setState((){kind=v.first;category=cats.keys.first;})),const SizedBox(height:14),ListTile(shape:const OutlineInputBorder(),title:const Text('Data'),subtitle:Text(DateFormat('dd/MM/yyyy').format(date)),trailing:const Icon(Icons.calendar_today),onTap:()async{final d=await showDatePicker(context:c,initialDate:date,firstDate:DateTime(2020),lastDate:DateTime(2100));if(d!=null)setState(()=>date=d);}),const SizedBox(height:14),TextField(controller:description,decoration:const InputDecoration(labelText:'Descrição')),const SizedBox(height:14),TextField(controller:amount,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:const InputDecoration(labelText:'Valor (R\$)')),const SizedBox(height:14),DropdownButtonFormField(value:category,decoration:const InputDecoration(labelText:'Categoria / forma de pagamento'),items:cats.entries.map((e)=>DropdownMenuItem(value:e.key,child:Text(e.value))).toList(),onChanged:(v)=>setState(()=>category=v!)),const SizedBox(height:14),TextField(controller:reference,decoration:const InputDecoration(labelText:'Observação opcional')),const SizedBox(height:20),FilledButton(onPressed:saving?null:save,child:Text(saving?'Salvando...':'SALVAR'))]);}

class History extends StatefulWidget { const History(this.api,{super.key}); final CashApi api; @override State<History> createState()=>_HistoryState(); }
class _HistoryState extends State<History>{
  late DateTime start,end; late Future<List<dynamic>> data;
  @override void initState(){super.initState();start=monday(DateTime.now());end=start.add(const Duration(days:6));load();}
  void load()=>data=Future.wait([widget.api.list(start,end),widget.api.total(start,end)]);
  void quick(String value){final now=DateTime.now();setState((){switch(value){case 'Hoje':start=DateTime(now.year,now.month,now.day);end=start;break;case 'Semana':start=monday(now);end=start.add(const Duration(days:6));break;case 'Mês':start=DateTime(now.year,now.month);end=DateTime(now.year,now.month+1,0);break;default:start=DateTime(now.year);end=DateTime(now.year,12,31);}load();});}
  Future<void> pick(bool initial)async{final day=await showDatePicker(context:context,initialDate:initial?start:end,firstDate:DateTime(2020),lastDate:DateTime(2100));if(day!=null)setState((){if(initial){start=day;}else{end=day;}load();});}
  @override Widget build(BuildContext c)=>FutureBuilder<List<dynamic>>(future:data,builder:(c,s){
    if(!s.hasData)return const Center(child:CircularProgressIndicator());
    final list=s.data![0] as List<Move>;final total=s.data![1] as Totals;
    return ListView(padding:const EdgeInsets.all(18),children:[
      Text('Histórico',style:Theme.of(c).textTheme.headlineSmall),const SizedBox(height:10),
      Wrap(spacing:8,children:['Hoje','Semana','Mês','Ano'].map((v)=>ActionChip(label:Text(v=='Semana'?'Esta semana':v=='Mês'?'Este mês':v=='Ano'?'Este ano':v),onPressed:()=>quick(v))).toList()),const SizedBox(height:12),
      Row(children:[Expanded(child:ListTile(shape:const OutlineInputBorder(),title:const Text('De'),subtitle:Text(DateFormat('dd/MM/yyyy').format(start)),onTap:()=>pick(true))),const SizedBox(width:8),Expanded(child:ListTile(shape:const OutlineInputBorder(),title:const Text('Até'),subtitle:Text(DateFormat('dd/MM/yyyy').format(end)),onTap:()=>pick(false)))]),const SizedBox(height:12),
      TotalCard('Entradas',total.entry,green),TotalCard('Saídas',total.exit,red),TotalCard('Resultado',total.result,total.result<Decimal.zero?red:green),
      if(list.isEmpty)const Card(child:Padding(padding:EdgeInsets.all(18),child:Text('Nenhum lançamento neste período.'))),
      for(final item in list)Card(child:ListTile(leading:Icon(item.kind=='entrada'?Icons.arrow_downward:Icons.arrow_upward,color:item.kind=='entrada'?green:red),title:Text(item.description),subtitle:Text('${DateFormat('dd/MM/yyyy').format(item.date)} · ${(item.kind=='entrada'?entries:exits)[item.category]??item.category}${item.reference==null?'':'\n${item.reference}'}'),trailing:Text(money(item.amount),style:TextStyle(color:item.kind=='entrada'?green:red,fontWeight:FontWeight.bold))))
    ]);
  });
}
