import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/app_controller.dart';
import '../core/config.dart';
import '../core/media_picker.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/media_picker_field.dart';

class MovementsScreen extends StatefulWidget {
  const MovementsScreen({super.key});
  @override State<MovementsScreen> createState() => _MovementsScreenState();
}

class _MovementsScreenState extends State<MovementsScreen> {
  late Future<dynamic> _future; String _filter = 'ALL';
  String? _loadedScope;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = context.watch<AppController>().selectedGarageId ?? '';
    if (_loadedScope != scope) {
      _loadedScope = scope;
      _load();
    }
  }
  void _load() {
    final controller = context.read<AppController>();
    final garageId = controller.selectedGarageId;
    _future = controller.cachedGet(
      'movements_${garageId ?? 'all'}',
      ApiPaths.movements,
      query: garageId == null ? null : {'garageId': garageId},
    );
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24),
    child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 1400), child: Column(children: [
      PageHeader(title: 'যাত্রা', subtitle: 'Gate IN/OUT এবং সব movement history', action: FilledButton.icon(onPressed: () => _showGateOut(context), icon: const Icon(Icons.add_rounded), label: const Text('Gate OUT'))),
      const SizedBox(height: 20),
      Row(children: ['ALL','OUT','IN','CANCELLED'].map((status) => Padding(padding: const EdgeInsets.only(right: 8), child: ChoiceChip(label: Text(status == 'ALL' ? 'সব' : status), selected: _filter == status, onSelected: (_) => setState(() => _filter = status)))).toList()),
      const SizedBox(height: 14),
      Expanded(child: FutureBuilder<dynamic>(future: _future, builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const ShimmerBox(height: 360);
        final raw = snapshot.data; final items = raw is List ? raw : raw is Map && raw['records'] is List ? raw['records'] as List : const [];
        final filtered = items.where((e) => _filter == 'ALL' || (e as Map)['status'] == _filter).toList();
        if (filtered.isEmpty) return const EmptyState(icon: Icons.route_rounded, title: 'কোনো যাত্রা পাওয়া যায়নি', message: 'নতুন Gate OUT entry এখানে দেখা যাবে।');
        return RefreshIndicator(onRefresh: () async { setState(_load); await _future; }, child: ListView.separated(itemCount: filtered.length, separatorBuilder: (_, __) => const SizedBox(height: 10), itemBuilder: (context, index) => _MovementTile(item: Map<String,dynamic>.from(filtered[index] as Map), onGateIn: () => _showGateIn(context, '${(filtered[index] as Map)['id']}'))));
      })),
    ]))),
  );

  Future<void> _showGateOut(BuildContext context) async {
    final result = await showModalBottomSheet<bool>(context: context, isScrollControlled: true, useSafeArea: true, builder: (_) => const _GateOutSheet());
    if (result == true) setState(_load);
  }
  Future<void> _showGateIn(BuildContext context, String id) async {
    final result = await showModalBottomSheet<bool>(context: context, isScrollControlled: true, useSafeArea: true, builder: (_) => _GateInSheet(id: id));
    if (result == true) setState(_load);
  }
}

class _MovementTile extends StatelessWidget {
  const _MovementTile({required this.item, required this.onGateIn}); final Map<String,dynamic> item; final VoidCallback onGateIn;
  @override Widget build(BuildContext context) { final vehicle = item['vehicle'] is Map ? item['vehicle'] as Map : {}; final driver = item['driver'] is Map ? item['driver'] as Map : {}; final out = item['status'] == 'OUT'; final time = DateTime.tryParse('${item['outTime']}'); return Card(child: ListTile(contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10), leading: CircleAvatar(radius: 24, backgroundColor: (out ? AppColors.amber : AppColors.emerald).withValues(alpha: .15), child: Icon(out ? Icons.north_east_rounded : Icons.south_west_rounded, color: out ? const Color(0xFFD9862E) : AppColors.emerald)), title: Text('${vehicle['nameBn'] ?? vehicle['nameEn'] ?? 'যানবাহন'}', style: const TextStyle(fontWeight: FontWeight.w900)), subtitle: Text('${driver['nameBn'] ?? driver['nameEn'] ?? 'চালক'} • ${time == null ? '' : DateFormat('dd MMM, hh:mm a').format(time.toLocal())}\n${item['destination'] ?? 'গন্তব্য উল্লেখ নেই'}'), isThreeLine: true, trailing: out ? FilledButton.tonal(onPressed: onGateIn, child: const Text('Gate IN')) : StatusPill('${item['status']}', color: item['status'] == 'CANCELLED' ? AppColors.danger : AppColors.emerald))); }
}

class _GateOutSheet extends StatefulWidget { const _GateOutSheet(); @override State<_GateOutSheet> createState() => _GateOutSheetState(); }
class _GateOutSheetState extends State<_GateOutSheet> {
  final form = GlobalKey<FormState>(); final vehicle = TextEditingController(); final driver = TextEditingController(); final garage = TextEditingController(); final destination = TextEditingController(); final purpose = TextEditingController(); final odometer = TextEditingController(); bool saving = false; PickedMedia? photo;
  @override void dispose(){ vehicle.dispose(); driver.dispose(); garage.dispose(); destination.dispose(); purpose.dispose(); odometer.dispose(); super.dispose(); }
  Future<void> save() async { if(!form.currentState!.validate()) return; setState(()=>saving=true); try { final fields=<String,dynamic>{'vehicleId':vehicle.text.trim(),'driverId':driver.text.trim(),'garageId':garage.text.trim(),'destination':destination.text.trim(),'purpose':purpose.text.trim(),'outOdometer':double.tryParse(odometer.text)}; final synced=await context.read<AppController>().submitMultipart(method:'POST',path:ApiPaths.gateOut,filePath:photo!.path,fileName:photo!.name,fields:fields)!=null; if(mounted){ Navigator.pop(context,true); ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(synced ? 'Gate OUT সফল হয়েছে' : 'Gate OUT save করা যায়নি'))); } } catch(e){ if(mounted){setState(()=>saving=false); ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('$e')));} } }
  @override Widget build(BuildContext context) => _FormSheet(title:'নতুন Gate OUT', subtitle:'যানবাহন ছাড়ার তথ্য লিখুন', form:form, saving:saving, onSave:save, fields:[_field(vehicle,'Vehicle ID',Icons.directions_car_outlined),_field(driver,'Driver ID',Icons.badge_outlined),_field(garage,'Garage ID',Icons.warehouse_outlined),MediaPickerField(label:'Gate OUT ছবি',helperText:'Live camera অথবা device থেকে ছবি দিন',required:true,onChanged:(value)=>photo=value),const SizedBox(height:12),_field(destination,'গন্তব্য',Icons.location_on_outlined,required:false),_field(purpose,'যাত্রার উদ্দেশ্য',Icons.work_outline_rounded,required:false),_field(odometer,'Odometer (km)',Icons.speed_rounded,required:false,number:true)]);
}

class _GateInSheet extends StatefulWidget { const _GateInSheet({required this.id}); final String id; @override State<_GateInSheet> createState()=>_GateInSheetState(); }
class _GateInSheetState extends State<_GateInSheet>{ final form=GlobalKey<FormState>(); final odometer=TextEditingController(); final remarks=TextEditingController(); bool saving=false; PickedMedia? photo; @override void dispose(){odometer.dispose();remarks.dispose();super.dispose();} Future<void> save() async {if(!form.currentState!.validate())return;setState(()=>saving=true);try{final synced=await context.read<AppController>().submitMultipart(method:'PATCH',path:'${ApiPaths.gateIn}/${widget.id}',filePath:photo!.path,fileName:photo!.name,fields:{'inOdometer':double.tryParse(odometer.text),'inRemarks':remarks.text.trim()})!=null;if(mounted){Navigator.pop(context,true);ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(synced?'Gate IN সফল হয়েছে':'Gate IN save করা যায়নি')));}}catch(e){if(mounted){setState(()=>saving=false);ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('$e')));}}} @override Widget build(BuildContext context)=>_FormSheet(title:'Gate IN',subtitle:'ফেরার তথ্য নিশ্চিত করুন',form:form,saving:saving,onSave:save,fields:[MediaPickerField(label:'Gate IN ছবি',helperText:'Live camera অথবা device থেকে ছবি দিন',required:true,onChanged:(value)=>photo=value),const SizedBox(height:12),_field(odometer,'বর্তমান Odometer (km)',Icons.speed_rounded,number:true),_field(remarks,'ফেরার মন্তব্য',Icons.notes_rounded,required:false)]);}

Widget _field(TextEditingController controller,String label,IconData icon,{bool required=true,bool number=false})=>Padding(padding:const EdgeInsets.only(bottom:12),child:TextFormField(controller:controller,keyboardType:number?TextInputType.number:null,decoration:InputDecoration(labelText:label,prefixIcon:Icon(icon)),validator:(value)=>required&&(value?.trim().isEmpty??true)?'$label প্রয়োজন':null));
class _FormSheet extends StatelessWidget { const _FormSheet({required this.title,required this.subtitle,required this.form,required this.fields,required this.saving,required this.onSave}); final String title,subtitle;final GlobalKey<FormState> form;final List<Widget> fields;final bool saving;final VoidCallback onSave; @override Widget build(BuildContext context)=>Padding(padding:EdgeInsets.fromLTRB(24,24,24,24+MediaQuery.viewInsetsOf(context).bottom),child:SingleChildScrollView(child:Form(key:form,child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:620),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,mainAxisSize:MainAxisSize.min,children:[Row(children:[Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(title,style:Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight:FontWeight.w900)),Text(subtitle)])),IconButton(onPressed:()=>Navigator.pop(context),icon:const Icon(Icons.close_rounded))]),const SizedBox(height:22),...fields,const SizedBox(height:8),FilledButton(onPressed:saving?null:onSave,child:saving?const SizedBox(width:22,height:22,child:CircularProgressIndicator(strokeWidth:2)):const Text('সংরক্ষণ করুন'))]))))); }
