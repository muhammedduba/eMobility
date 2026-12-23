import 'package:flutter/material.dart';
import 'package:scooter_app/presentation/resources/color_manager.dart';

class ModeItem extends StatelessWidget {
  final IconData icon;
  final String title ;
  final bool  isChosen;
  final Function onTap;
  const ModeItem({super.key,this.icon=Icons.electric_scooter,this.title='Normal',this.isChosen=false, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(color: Colors.transparent,
      child: InkWell(
        onTap:() {
          onTap();
        },
        child: Card(
          child: Container(
            height: 100,width: 75,
            decoration: BoxDecoration(
                border: Border.all(color:isChosen? ColorManager.boldPrimary: ColorManager.grey1)),
            child: Column(
              children: [
                Icon(icon,size: 75,color:isChosen? ColorManager.boldPrimary:ColorManager.white ,),
                Text(title,style: TextStyle(color: isChosen? ColorManager.boldPrimary:ColorManager.white
                ),)
              ],
            ),
          ),
        ),
      ),
    );
  }
}
