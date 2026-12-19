import 'package:flutter/material.dart';
import 'model.dart';

const forest = Color(0xff143f35);
const lime = Color(0xffd6f580);
const track = Color(0xff396057);
const mist = Color(0xffd4e5dc);

ThemeData trackerTheme(Brightness brightness) {
  final light = brightness == Brightness.light;
  final canvas = light ? const Color(0xfff5f6f2) : const Color(0xff101916);
  final paper = light ? Colors.white : const Color(0xff1c2a25);
  final ink = light ? const Color(0xff142e28) : const Color(0xffe7f1eb);
  final soft = light ? const Color(0xffe3ede7) : const Color(0xff294b41);
  final scheme = ColorScheme.fromSeed(seedColor:forest, brightness:brightness).copyWith(
    primary:light ? forest : lime, onPrimary:light ? Colors.white : forest,
    surface:paper, onSurface:ink, onSurfaceVariant:light ? const Color(0xff576b64) : mist,
    secondaryContainer:soft, onSecondaryContainer:light ? forest : mist,
    outlineVariant:light ? const Color(0xffe2e8e3) : track);
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
  final border = OutlineInputBorder(borderRadius:shape.borderRadius.resolve(TextDirection.ltr),
    borderSide:BorderSide(color:scheme.outlineVariant));
  return ThemeData(useMaterial3:true, colorScheme:scheme, scaffoldBackgroundColor:canvas,
    cardTheme:CardThemeData(color:paper,elevation:0,margin:const EdgeInsets.only(bottom:12),
      shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(20))),
    filledButtonTheme:FilledButtonThemeData(style:FilledButton.styleFrom(
      minimumSize:const Size(48,46),shape:shape,padding:const EdgeInsets.symmetric(horizontal:14,vertical:10))),
    textButtonTheme:TextButtonThemeData(style:TextButton.styleFrom(
      minimumSize:const Size(44,44),padding:const EdgeInsets.symmetric(horizontal:6,vertical:8))),
    appBarTheme:AppBarTheme(centerTitle:false,backgroundColor:canvas,foregroundColor:ink,
      scrolledUnderElevation:0,titleTextStyle:TextStyle(fontSize:22,fontWeight:FontWeight.w700,color:ink)),
    inputDecorationTheme:InputDecorationTheme(filled:true,fillColor:paper,border:border,enabledBorder:border,
      focusedBorder:border.copyWith(borderSide:BorderSide(color:scheme.primary,width:2))),
    navigationBarTheme:NavigationBarThemeData(backgroundColor:paper,indicatorColor:soft,height:72,
      labelTextStyle:WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(color:selected ? scheme.primary : scheme.onSurfaceVariant,
          fontSize:12,fontWeight:selected ? FontWeight.w700 : FontWeight.w500);
      })));
}

class SummaryPanel extends StatelessWidget {
  final List<Widget> children;
  const SummaryPanel({required this.children,super.key});
  @override
  Widget build(BuildContext context) => Container(
    padding:const EdgeInsets.symmetric(horizontal:20,vertical:16),
    decoration:BoxDecoration(color:forest,borderRadius:BorderRadius.circular(24)),
    child:DefaultTextStyle.merge(style:const TextStyle(color:mist),
      child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:children)));
}

class MacroBars extends StatelessWidget {
  final Macros values;
  final Macros? targets;
  const MacroBars(this.values,this.targets,{super.key});
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder:(context,box) {
    final wide = box.maxWidth >= MediaQuery.textScalerOf(context).scale(275);
    final metrics = <Widget>[
      for (final (label,value,goal,color) in [
        ('Protein',values.protein,targets?.protein,lime),
        ('Carbs',values.carbs,targets?.carbs,const Color(0xff9cd9d4)),
        ('Fat',values.fat,targets?.fat,const Color(0xffffb992)),
      ]) Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Text(label,style:const TextStyle(fontSize:13)),
        Text(goal==null ? '${quantity(value)} g' : '${quantity(value)} / ${quantity(goal)} g',
          style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w600)),
        if (goal!=null && goal>0) ...[
          const SizedBox(height:7),
          ExcludeSemantics(child:LinearProgressIndicator(value:(value/goal).clamp(0.0,1.0),
            minHeight:5,color:color,backgroundColor:track,borderRadius:BorderRadius.circular(4))),
        ],
      ]),
    ];
    return wide ? Row(crossAxisAlignment:CrossAxisAlignment.start,spacing:12,
      children:[for(final metric in metrics) Expanded(child:metric)]) :
      Column(spacing:10,children:metrics);
  });
}

class SectionHeading extends StatelessWidget {
  final String title;
  final Widget action;
  const SectionHeading(this.title,this.action,{super.key});
  @override
  Widget build(BuildContext context) => Padding(padding:const EdgeInsets.symmetric(vertical:6),
    child:Wrap(alignment:WrapAlignment.spaceBetween,crossAxisAlignment:WrapCrossAlignment.center,
      spacing:8,children:[Text(title,style:Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight:FontWeight.w700)),action]));
}
