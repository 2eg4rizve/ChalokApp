import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_controller.dart';
import '../core/config.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class DriversScreen extends StatefulWidget {
  const DriversScreen({super.key});
  @override State<DriversScreen> createState()=>_DriversScreenState();
}
class _DriversScreenState extends State<DriversScreen>{
  late Future<dynamic> future; String query='';
  @override void initState(){super.initState();future=context.read<AppController>().cachedGet('drivers',ApiPaths.drivers);}
  @override Widget build(BuildContext context)=>Padding(padding:const EdgeInsets.all(24),child:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:1400),child:Column(children:[
    const PageHeader(title:'চালক',subtitle:'চালকের availability, license এবং profile'),const SizedBox(height:18),
    TextField(onChanged:(value)=>setState(()=>query=value.toLowerCase()),decoration:const InputDecoration(hintText:'নাম, ফোন বা লাইসেন্স দিয়ে খুঁজুন',prefixIcon:Icon(Icons.search_rounded))),const SizedBox(height:14),
    Expanded(child:FutureBuilder<dynamic>(future:future,builder:(context,snapshot){if(snapshot.connectionState==ConnectionState.waiting)return const ShimmerBox(height:400);final raw=snapshot.data;final items=(raw is List?raw:raw is Map&&raw['data'] is List?raw['data']:const []).where((e){final x=e as Map;return '${x['nameBn']} ${x['nameEn']} ${x['phone']} ${x['licenseNo']}'.toLowerCase().contains(query);}).toList();if(items.isEmpty)return const EmptyState(icon:Icons.badge_outlined,title:'কোনো চালক পাওয়া যায়নি',message:'Backend-এ চালক যোগ হলে এখানে দেখা যাবে।');return LayoutBuilder(builder:(context,c){final grid=c.maxWidth>850;return grid?GridView.builder(gridDelegate:const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent:420,mainAxisExtent:152,crossAxisSpacing:12,mainAxisSpacing:12),itemCount:items.length,itemBuilder:(_,i)=>_DriverCard(Map<String,dynamic>.from(items[i] as Map))):ListView.separated(itemCount:items.length,separatorBuilder:(_,__)=>const SizedBox(height:10),itemBuilder:(_,i)=>_DriverCard(Map<String,dynamic>.from(items[i] as Map)));});})),
  ]))));
}
class _DriverCard extends StatelessWidget{const _DriverCard(this.item);final Map<String,dynamic> item;@override Widget build(BuildContext context){final available=item['isAvailable']==true;return Card(child:Padding(padding:const EdgeInsets.all(17),child:Row(children:[CircleAvatar(radius:30,backgroundColor:AppColors.mint,backgroundImage:item['photoUrl'] is String?NetworkImage('${item['photoUrl']}'):null,child:item['photoUrl']==null?const Icon(Icons.person_rounded,color:AppColors.forest):null),const SizedBox(width:14),Expanded(child:Column(mainAxisAlignment:MainAxisAlignment.center,crossAxisAlignment:CrossAxisAlignment.start,children:[Text('${item['nameBn']??item['nameEn']??'নাম নেই'}',maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:16,fontWeight:FontWeight.w900)),const SizedBox(height:3),Text('${item['phone']??''}'),const SizedBox(height:9),Wrap(spacing:7,children:[StatusPill(available?'উপলভ্য':'যাত্রায়',color:available?AppColors.emerald:const Color(0xFFD9862E)),if(item['isVerified']==true)const StatusPill('Verified',color:AppColors.blue)])])),IconButton(onPressed:(){},icon:const Icon(Icons.more_vert_rounded))])));}}

