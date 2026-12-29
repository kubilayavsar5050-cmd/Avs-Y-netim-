import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

const apiKey = String.fromEnvironment('FIREBASE_API_KEY');
const appId = String.fromEnvironment('FIREBASE_APP_ID');
const senderId = String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID');
const projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  var ready = false;
  if ([apiKey, appId, senderId, projectId].every((v) => v.isNotEmpty)) {
    try {
      await Firebase.initializeApp(options: const FirebaseOptions(
        apiKey: apiKey, appId: appId, messagingSenderId: senderId,
        projectId: projectId,
      ));
      ready = true;
    } catch (_) {}
  }
  runApp(AvsApp(firebaseReady: ready));
}

class AvsApp extends StatelessWidget {
  final bool firebaseReady;
  const AvsApp({super.key, required this.firebaseReady});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'AVS Yönetim', debugShowCheckedModeBanner: false,
    theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff17685d)), useMaterial3: true),
    home: firebaseReady ? const AuthGate() : const SetupPage(),
  );
}

class SetupPage extends StatelessWidget {
  const SetupPage({super.key});
  @override
  Widget build(BuildContext context) => const Scaffold(
    body: Center(child: Padding(padding: EdgeInsets.all(26), child: Column(
      mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.inventory_2_outlined, size: 64, color: Color(0xff17685d)),
        SizedBox(height: 14), Text('AVS YÖNETİM', style: TextStyle(fontSize: 27, fontWeight: FontWeight.bold)),
        SizedBox(height: 12),
        Text('Uygulama paketi hazır. Çevrimiçi kullanım için Firebase bağlantı bilgileri henüz eklenmemiş. Kurulum rehberindeki adımları tamamlayın.', textAlign: TextAlign.center),
      ],
    ))),
  );
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});
  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
    stream: FirebaseAuth.instance.authStateChanges(),
    builder: (context, s) {
      if (s.connectionState == ConnectionState.waiting) return const LoadingPage();
      return s.data == null ? const LoginPage() : const MainPage();
    },
  );
}

class LoadingPage extends StatelessWidget {
  const LoadingPage({super.key});
  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: CircularProgressIndicator()));
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}
class _LoginPageState extends State<LoginPage> {
  final email = TextEditingController(), password = TextEditingController();
  bool register = false, busy = false;
  String error = '';
  Future<void> submit() async {
    if (email.text.trim().isEmpty || password.text.length < 6) {
      setState(() => error = 'E-posta girin; şifre en az 6 karakter olmalı.'); return;
    }
    setState(() { busy = true; error = ''; });
    try {
      if (register) {
        final c = await FirebaseAuth.instance.createUserWithEmailAndPassword(email: email.text.trim(), password: password.text);
        await FirebaseFirestore.instance.collection('users').doc(c.user!.uid).set({
          'email': email.text.trim(), 'role': 'pending', 'active': false,
          'createdAt': FieldValue.serverTimestamp(),
        });
      } else {
        await FirebaseAuth.instance.signInWithEmailAndPassword(email: email.text.trim(), password: password.text);
      }
    } on FirebaseAuthException catch (e) {
      setState(() => error = e.message ?? 'Giriş yapılamadı (${e.code}).');
    } catch (e) { setState(() => error = 'İşlem başarısız: $e'); }
    if (mounted) setState(() => busy = false);
  }
  @override
  void dispose() { email.dispose(); password.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Scaffold(body: Center(child: SingleChildScrollView(
    padding: const EdgeInsets.all(24), child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 440), child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Icon(Icons.inventory_2_outlined, size: 64, color: Color(0xff17685d)),
        const SizedBox(height: 10), const Text('AVS YÖNETİM', textAlign: TextAlign.center, style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
        const Text('Son kullanma tarihi ve depo yönetimi', textAlign: TextAlign.center),
        const SizedBox(height: 28),
        TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'E-posta', border: OutlineInputBorder())),
        const SizedBox(height: 12),
        TextField(controller: password, obscureText: true, decoration: const InputDecoration(labelText: 'Şifre (en az 6 karakter)', border: OutlineInputBorder())),
        if (error.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: Text(error, style: const TextStyle(color: Colors.red))),
        const SizedBox(height: 18),
        FilledButton(onPressed: busy ? null : submit, child: Text(busy ? 'Bekleyin…' : register ? 'Personel hesabı oluştur' : 'Giriş yap')),
        TextButton(onPressed: busy ? null : () => setState(() { register = !register; error = ''; }), child: Text(register ? 'Giriş ekranına dön' : 'Personel kaydı oluştur')),
        const Text('Yeni personel hesapları yönetici onayı verilene kadar kullanıma açılmaz.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12)),
      ],
    )),
  )));
}

class MainPage extends StatefulWidget {
  const MainPage({super.key});
  @override
  State<MainPage> createState() => _MainPageState();
}
class _MainPageState extends State<MainPage> {
  int tab = 0;
  final db = FirebaseFirestore.instance;
  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    return StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(
      stream: db.collection('users').doc(uid).snapshots(),
      builder: (context, s) {
        if (!s.hasData) return const LoadingPage();
        final p = s.data!.data() ?? {};
        if (p['active'] != true) return Scaffold(
          appBar: AppBar(title: const Text('AVS Yönetim'), actions: [IconButton(onPressed: () => FirebaseAuth.instance.signOut(), icon: const Icon(Icons.logout))]),
          body: const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('Hesabınız yönetici onayı bekliyor.'))),
        );
        final isAdmin = p['role'] == 'admin';
        final pages = <Widget>[Dashboard(db: db), ProductPage(db: db, admin: isAdmin), WarehousePage(db: db, admin: isAdmin), if (isAdmin) UserPage(db: db)];
        final labels = <String>['Özet','Ürünler','Depolar',if (isAdmin) 'Personel'];
        final index = tab.clamp(0, pages.length - 1);
        return Scaffold(
          appBar: AppBar(title: Text('AVS YÖNETİM · ${labels[index]}'), actions: [IconButton(tooltip: 'Çıkış', onPressed: () => FirebaseAuth.instance.signOut(), icon: const Icon(Icons.logout))]),
          body: pages[index],
          bottomNavigationBar: NavigationBar(selectedIndex: index, onDestinationSelected: (v) => setState(() => tab = v), destinations: [
            const NavigationDestination(icon: Icon(Icons.dashboard_outlined), label: 'Özet'),
            const NavigationDestination(icon: Icon(Icons.inventory_2_outlined), label: 'Ürünler'),
            const NavigationDestination(icon: Icon(Icons.warehouse_outlined), label: 'Depolar'),
            if (isAdmin) const NavigationDestination(icon: Icon(Icons.people_outline), label: 'Personel'),
          ]),
          floatingActionButton: index == 1 ? FloatingActionButton.extended(onPressed: () => productDialog(context, db), icon: const Icon(Icons.add), label: const Text('Ürün ekle')) : index == 2 && isAdmin ? FloatingActionButton.extended(onPressed: () => warehouseDialog(context, db), icon: const Icon(Icons.add), label: const Text('Depo ekle')) : null,
        );
      },
    );
  }
}

class Dashboard extends StatelessWidget {
  final FirebaseFirestore db;
  const Dashboard({super.key, required this.db});
  @override
  Widget build(BuildContext context) => StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
    stream: db.collection('products').snapshots(),
    builder: (context, s) {
      final docs = s.data?.docs ?? [];
      final now = DateTime.now();
      int expired = 0, soon = 0;
      for (final d in docs) {
        final date = (d.data()['expiry'] as Timestamp?)?.toDate();
        if (date == null) continue;
        if (date.isBefore(DateTime(now.year,now.month,now.day))) expired++;
        else if (date.difference(now).inDays <= 30) soon++;
      }
      return ListView(padding: const EdgeInsets.all(16), children: [
        const Text('Stok ve tarih durumu', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        Row(children: [Expanded(child: metric('Toplam ürün', '${docs.length}', Icons.inventory_2)), const SizedBox(width: 8), Expanded(child: metric('30 gün içinde', '$soon', Icons.warning_amber))]),
        const SizedBox(height: 8), metric('Tarihi geçmiş', '$expired', Icons.event_busy),
        const SizedBox(height: 18), const Text('Yaklaşan tarihler', style: TextStyle(fontWeight: FontWeight.bold)),
        ...docs.where((d) { final x=(d.data()['expiry'] as Timestamp?)?.toDate(); return x != null && x.difference(now).inDays <= 30; }).take(12).map((d) => ProductTile(data: d.data())),
      ]);
    },
  );
  Widget metric(String label, String value, IconData icon) => Card(child: Padding(padding: const EdgeInsets.all(15), child: Row(children: [Icon(icon,size:28),const SizedBox(width:10),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(label),Text(value,style:const TextStyle(fontSize:24,fontWeight:FontWeight.bold))]))])));
}

class ProductPage extends StatelessWidget {
  final FirebaseFirestore db; final bool admin;
  const ProductPage({super.key, required this.db, required this.admin});
  @override
  Widget build(BuildContext context) => StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
    stream: db.collection('products').orderBy('expiry').snapshots(),
    builder: (context,s) {
      if (s.hasError) return Center(child: Text('Ürünler yüklenemedi: ${s.error}'));
      if (!s.hasData) return const LoadingPage();
      if (s.data!.docs.isEmpty) return const Center(child: Text('Ürün bulunamadı. + ile ürün ekleyin.'));
      return ListView(children: s.data!.docs.map((d) => ProductTile(data:d.data(), onDelete: admin ? () => d.reference.delete() : null)).toList());
    },
  );
}
class ProductTile extends StatelessWidget {
  final Map<String,dynamic> data; final VoidCallback? onDelete;
  const ProductTile({super.key,required this.data,this.onDelete});
  @override
  Widget build(BuildContext context) {
    final date=(data['expiry'] as Timestamp?)?.toDate();
    final days=date?.difference(DateTime.now()).inDays ?? 9999;
    return ListTile(
      leading: Icon(Icons.inventory_2_outlined,color:days<0?Colors.red:days<=30?Colors.orange:Colors.green),
      title: Text(data['name'] ?? 'Ürün'),
      subtitle: Text('${data['warehouseName'] ?? 'Depo belirtilmemiş'} · SKT: ${date==null?'-':DateFormat('dd.MM.yyyy').format(date)}'),
      trailing: Row(mainAxisSize:MainAxisSize.min,children:[Text('Adet: ${data['quantity'] ?? 0}'),if(onDelete!=null) IconButton(icon:const Icon(Icons.delete_outline),onPressed:onDelete)]),
    );
  }
}
class WarehousePage extends StatelessWidget {
  final FirebaseFirestore db; final bool admin;
  const WarehousePage({super.key,required this.db,required this.admin});
  @override
  Widget build(BuildContext context)=>StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('warehouses').orderBy('name').snapshots(),builder:(context,s){
    if(s.hasError)return Center(child:Text('Depolar yüklenemedi: ${s.error}'));
    if(!s.hasData)return const LoadingPage();
    return ListView(children:s.data!.docs.map((d)=>ListTile(leading:const Icon(Icons.warehouse_outlined),title:Text(d.data()['name']??''),subtitle:Text(d.data()['description']??''),trailing:admin?IconButton(icon:const Icon(Icons.delete_outline),onPressed:()=>d.reference.delete()):null)).toList());
  });
}
class UserPage extends StatelessWidget {
  final FirebaseFirestore db;
  const UserPage({super.key,required this.db});
  @override
  Widget build(BuildContext context)=>StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('users').snapshots(),builder:(context,s){
    if(s.hasError)return Center(child:Text('Personel yüklenemedi: ${s.error}'));
    if(!s.hasData)return const LoadingPage();
    return ListView(children:s.data!.docs.map((d){
      final u=d.data(); final active=u['active']==true;
      return ListTile(leading:const Icon(Icons.person_outline),title:Text(u['email']??''),subtitle:Text('${u['role']??'pending'} · ${active?'Aktif':'Onay bekliyor'}'),trailing:PopupMenuButton<String>(onSelected:(v)async{
        if(v=='staff') await d.reference.update({'role':'staff','active':true});
        if(v=='admin') await d.reference.update({'role':'admin','active':true});
        if(v=='disable') await d.reference.update({'active':false});
      },itemBuilder:(_)=>const [PopupMenuItem(value:'staff',child:Text('Personel olarak etkinleştir')),PopupMenuItem(value:'admin',child:Text('Yönetici yap')),PopupMenuItem(value:'disable',child:Text('Erişimi kapat'))]));
    }).toList());
  });
}

Future<void> productDialog(BuildContext context,FirebaseFirestore db) async {
  final name=TextEditingController(),barcode=TextEditingController(),qty=TextEditingController(text:'1');
  DateTime expiry=DateTime.now().add(const Duration(days:30));
  String? warehouseId,warehouseName;
  await showDialog(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,set)=>AlertDialog(
    title:const Text('Ürün ekle'),
    content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
      TextField(controller:name,decoration:const InputDecoration(labelText:'Ürün adı')),
      TextField(controller:barcode,decoration:const InputDecoration(labelText:'Barkod (isteğe bağlı)')),
      TextField(controller:qty,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Stok miktarı')),
      const SizedBox(height:8),
      StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('warehouses').snapshots(),builder:(context,s)=>DropdownButtonFormField<String>(
        value:warehouseId,decoration:const InputDecoration(labelText:'Depo'),
        items:(s.data?.docs??[]).map((d)=>DropdownMenuItem(value:d.id,child:Text(d.data()['name']??''))).toList(),
        onChanged:(v){set(()=>warehouseId=v);final found=(s.data?.docs??[]).where((d)=>d.id==v);warehouseName=found.isEmpty?null:found.first.data()['name'];},
      )),
      TextButton.icon(onPressed:()async{final d=await showDatePicker(context:ctx,firstDate:DateTime(2000),lastDate:DateTime(2100),initialDate:expiry);if(d!=null)set(()=>expiry=d);},icon:const Icon(Icons.calendar_month),label:Text('SKT: ${DateFormat('dd.MM.yyyy').format(expiry)}')),
    ])),
    actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('İptal')),FilledButton(onPressed:()async{
      if(name.text.trim().isEmpty||warehouseId==null||int.tryParse(qty.text)==null)return;
      await db.collection('products').add({'name':name.text.trim(),'barcode':barcode.text.trim(),'quantity':int.parse(qty.text),'warehouseId':warehouseId,'warehouseName':warehouseName,'expiry':Timestamp.fromDate(expiry),'createdAt':FieldValue.serverTimestamp(),'createdBy':FirebaseAuth.instance.currentUser!.uid});
      if(ctx.mounted)Navigator.pop(ctx);
    },child:const Text('Kaydet'))],
  )));
  name.dispose();barcode.dispose();qty.dispose();
}
Future<void> warehouseDialog(BuildContext context,FirebaseFirestore db)async{
  final name=TextEditingController(),desc=TextEditingController();
  await showDialog(context:context,builder:(ctx)=>AlertDialog(title:const Text('Yeni depo'),content:Column(mainAxisSize:MainAxisSize.min,children:[TextField(controller:name,decoration:const InputDecoration(labelText:'Depo adı')),TextField(controller:desc,decoration:const InputDecoration(labelText:'Açıklama'))]),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('İptal')),FilledButton(onPressed:()async{if(name.text.trim().isEmpty)return;await db.collection('warehouses').add({'name':name.text.trim(),'description':desc.text.trim(),'createdAt':FieldValue.serverTimestamp()});if(ctx.mounted)Navigator.pop(ctx);},child:const Text('Kaydet'))]));
  name.dispose();desc.dispose();
}
